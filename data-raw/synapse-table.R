# Compact tables of synapses for a public malecns release
#
# Starts from the Janelia flat connectome table with one row per synapse and
# writes two files that together have exactly the same rows:
# *-neurons.parquet    both partners are neurons (:Neuron in neuprint)
# *-fragments.parquet  all the others, only needed for all_segments=TRUE
#
# Nothing is lost (checked below) but the files are much smaller because
# 1. rows are sorted by presynaptic body, then T-bar position
# 2. postsynaptic positions are offsets from the T-bar (int8)
# 3. x,y,z for each T-bar are packed into one int64, since they repeat together
# 4. they use zstd level 19. Brotli is ~4% smaller but R's arrow package often
#    cannot read it.
# The formula to unpack the positions is stored in the metadata of each file.
#
# Needs a 7 GB download, 36 GB of memory and a couple of minutes to run.
# mcns_synapse_data() reads the results.

devtools::load_all()

dataset <- "male-cns:v1.0"
version <- release_version(dataset)
# change this if you already have the source file somewhere else
datadir <- getOption("malecns.synapse_build_dir", mcns_data_dir())

pack_synapses <- "
  (z_pre::BIGINT << 34) | (y_pre::BIGINT << 17) | x_pre AS xyz_pre,
  body_pre, conf_pre,
  (x_post - x_pre)::TINYINT AS dx,
  (y_post - y_pre)::TINYINT AS dy,
  (z_post - z_pre)::TINYINT AS dz,
  body_post, conf_post, primary_post::VARCHAR AS primary_post"

# Number of rows and a checksum that does not depend on their order. Also the
# largest x or y, which must be < 2^17 to be packed. (Offsets > 127 are errors.)
synapse_checksum <- function(con, from) {
  DBI::dbGetQuery(con, paste("
    SELECT count(*) AS n, max(greatest(x_pre, y_pre)) AS maxxy, sum(hash(
      x_pre::INT, y_pre::INT, z_pre::INT, body_pre::BIGINT, conf_pre::FLOAT,
      x_post::INT, y_post::INT, z_post::INT, body_post::BIGINT,
      conf_post::FLOAT, primary_post::VARCHAR)::HUGEINT)::VARCHAR AS checksum
    FROM", from))
}

write_synapses <- function(con, syn, outfile, info) {
  duckdb::duckdb_register_arrow(con, "syn", syn)
  on.exit(duckdb::duckdb_unregister_arrow(con, "syn"))
  DBI::dbExecute(con, sprintf(
    "COPY (
       SELECT %s FROM syn
       ORDER BY body_pre, z_pre, y_pre, x_pre, body_post, z_post, y_post, x_post
     ) TO '%s' (FORMAT parquet, COMPRESSION zstd, COMPRESSION_LEVEL 19,
                ROW_GROUP_SIZE 122880, KV_METADATA {%s})",
    pack_synapses, outfile,
    paste0(names(info), ": '", info, "'", collapse = ", ")))
  # unpacking must give exactly what we started with
  before <- synapse_checksum(con, "syn")
  after <- synapse_checksum(con, paste0("(", synapse_table_sql(outfile), ")"))
  stopifnot(identical(before, after), before$maxxy < 2^17)
  message(outfile, "\n", before$n, " synapses, ", file.size(outfile),
          " bytes, md5 ", tools::md5sum(outfile))
  before$n
}

f <- sprintf("syn-partners-male-cns-%s-minconf-0.5", version)
infile <- file.path(datadir, paste0(f, ".feather"))
if (!file.exists(infile))
  download_file(sprintf(
    "https://storage.googleapis.com/flyem-male-cns/%s/connectome-data/flat-connectome/%s.feather",
    version, f), infile)

source_table <- arrow::open_dataset(infile, format = "feather")
neurons <- mcns_neuron_list(mcns_neuprint(dataset = dataset))$bodyid
neurons <- arrow::Array$create(neurons, type = arrow::int64())

con <- synapse_con()
# sorting uses temporary files beyond this
DBI::dbExecute(con, "SET memory_limit = '32GB'")
DBI::dbExecute(con, sprintf("SET temp_directory = '%s'", tempdir()))

info <- c(
  dataset = dataset,
  source = paste0(basename(infile), " md5:", unname(tools::md5sum(infile))),
  sorted_by = "body_pre, z_pre, y_pre, x_pre, body_post",
  decode = paste0(synapse_xyz_sql, collapse = ", "))

syn <- source_table %>%
  dplyr::filter(body_pre %in% neurons & body_post %in% neurons) %>%
  dplyr::compute()
n1 <- write_synapses(
  con, syn, file.path(datadir, paste0(f, "-neurons.parquet")),
  c(info, subset = "both partners are neurons (:Neuron in neuprint)"))
rm(syn)
gc()

syn <- source_table %>%
  dplyr::filter(!(body_pre %in% neurons & body_post %in% neurons)) %>%
  dplyr::compute()
n2 <- write_synapses(
  con, syn, file.path(datadir, paste0(f, "-fragments.parquet")),
  c(info, subset = "at least one partner is not a neuron in neuprint"))
stopifnot(n1 + n2 == nrow(source_table))
