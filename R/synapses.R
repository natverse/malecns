#' Lazy access to malecns synapses
#'
#' @description Returns a lazy \pkg{dbplyr} table with one row per synapse for
#'   use with \pkg{dplyr} verbs. Nothing is read until you
#'   \code{dplyr::\link[dplyr]{collect}} the result.
#'
#' @details This needs a local table of synapses, which you can get with
#'   \code{\link{mcns_download_synapses}}, as well as the \pkg{duckdb} and
#'   \pkg{dbplyr} packages. The \code{malecns.synapses} option records the
#'   location of the table. The table is made by \code{data-raw/synapse-table.R}
#'   in the package source.
#'
#'   As for \code{\link{mcns_connection_table}}, by default both partners must
#'   be neurons, so counting synapses gives the same weights. Many output
#'   synapses are onto small fragments (70\% for one of the DNa02 neurons).
#'   \code{all_segments=TRUE} includes them, but needs a second table (ending in
#'   \code{-fragments.parquet}, in the same folder) that is not yet available for
#'   download.
#'
#'   The table is sorted by \code{body_pre}, so choosing a few presynaptic
#'   neurons is fastest. Positions are packed in the file and calculated when
#'   needed, but you can filter on them just like any other column.
#'
#' @param details Whether to add positions and confidence scores.
#' @param all_segments Whether to include synapses with fragments as well as
#'   those between neurons, as in
#'   \code{neuprintr::\link[neuprintr]{neuprint_connection_table}}.
#' @param path Path to the table of synapses between neurons or to a folder
#'   containing tables for one or more releases.
#' @param dataset The dataset that the table must contain. Defaults to the
#'   active dataset, see \code{\link{choose_mcns_dataset}}. A table for
#'   \code{male-cns:v1.0} can also be used for \code{male-cns:v1.0.1}, which has
#'   the same segmentation.
#'
#' @return A lazy \code{tbl}. Column names are the same as in the tables from
#'   \url{https://male-cns.janelia.org/download/}:
#'   \itemize{
#'   \item \code{body_pre,body_post} body ids
#'   \item \code{primary_post} neuropil containing the postsynaptic site
#'   }
#'   and with \code{details=TRUE}:
#'   \itemize{
#'   \item \code{x_pre,y_pre,z_pre} position of the T-bar in 8 nm voxels
#'   \item \code{x_post,y_post,z_post} position of the postsynaptic site in
#'     8 nm voxels
#'   \item \code{conf_pre,conf_post} confidence scores
#'   }
#' @seealso \code{\link{mcns_download_synapses}},
#'   \code{\link{mcns_synapses_in_mesh}},
#'   \code{\link{mcns_connection_table}}
#' @export
#' @examples
#' \dontrun{
#' library(dplyr)
#' mcns_download_synapses()
#' # outputs of DNa02 by neuropil
#' dna02 <- mcns_ids("DNa02")
#' mcns_synapse_data() %>%
#'   filter(body_pre %in% dna02) %>%
#'   count(primary_post, sort = TRUE) %>%
#'   collect()
#'
#' # weights are the same as mcns_connection_table(dna02, partners = "outputs")
#' mcns_synapse_data() %>%
#'   filter(body_pre %in% dna02) %>%
#'   count(body_pre, body_post, name = "weight", sort = TRUE) %>%
#'   collect()
#' # total number of outputs including those onto fragments
#' mcns_synapse_data(all_segments = TRUE) %>%
#'   filter(body_pre %in% dna02) %>%
#'   count(body_pre) %>%
#'   collect()
#'
#' # connection strengths for all T-bars inside a cuboid
#' mcns_synapse_data(details = TRUE) %>%
#'   filter(between(x_pre, 40000, 42000), between(y_pre, 30000, 32000),
#'          between(z_pre, 20000, 22000)) %>%
#'   count(body_pre, body_post, name = "weight", sort = TRUE) %>%
#'   collect()
#' }
mcns_synapse_data <- function(details=FALSE, all_segments=FALSE,
                              path=getOption("malecns.synapses"),
                              dataset=getOption("malecns.dataset",
                                                default = "male-cns:v1.0.1")) {
  if(is.null(path))
    stop("Please use mcns_download_synapses() to download the synapse table or ",
         "set option malecns.synapses to its location.")
  path=path.expand(path)
  if(dir.exists(path)) {
    dir=path
    path=find_synapse_file(dir, dataset)
    if(is.na(path))
      stop("Cannot find a synapse table for `", dataset, "` in: ", dir,
           "\nPlease use mcns_download_synapses() to download it.")
  }
  if(isTRUE(all_segments)) {
    if(!grepl("-neurons\\.parquet$", path))
      stop("all_segments=TRUE needs a file name ending in -neurons.parquet so ",
           "that the matching -fragments.parquet file can be found")
    path=c(path, sub("-neurons\\.parquet$", "-fragments.parquet", path))
  }
  if(!file.exists(path[1]))
    stop("Cannot find synapse table: ", path[1])
  if(!all(file.exists(path)))
    stop("all_segments=TRUE needs a second table that is not yet available for ",
         "download.\nCannot find: ", path[2])
  con=synapse_con()
  for(p in path) {
    found=synapse_table_dataset(con, p)
    if(!isTRUE(same_segmentation(found, dataset)))
      stop("The synapse table is for `", found, "` but you asked for `",
           dataset, "`.\nSee ?choose_mcns_dataset")
  }
  dplyr::tbl(con, dplyr::sql(synapse_table_sql(path, details = details)))
}

#' Find synapses inside a mesh
#'
#' @details Synapses inside the bounding box of the mesh are read into R and
#'   then tested with \code{nat::\link[nat]{pointsinside}}. This is much faster
#'   when the natcpp package is installed.
#'
#' @param surf A mesh (\code{mesh3d} or \code{hxsurf}).
#' @param syn A table of synapses with positions in 8 nm voxels, normally from
#'   \code{\link{mcns_synapse_data}}. Filter this first if you only want some
#'   neurons.
#' @param point Whether the presynaptic or postsynaptic location must be inside
#'   the mesh.
#' @param units Units of \code{surf}. Use \code{raw} for 8 nm voxels, which
#'   includes the meshes from
#'   \code{neuprintr::\link[neuprintr]{neuprint_ROI_mesh}}.
#'
#' @return A data frame with the rows of \code{syn} that are inside the mesh.
#' @seealso \code{\link{mcns_synapse_data}}
#' @export
#' @examples
#' \dontrun{
#' library(dplyr)
#' # everything inside the right lateral horn
#' lh <- neuprintr::neuprint_ROI_mesh("LH(R)", conn = mcns_neuprint())
#' lhsyn <- mcns_synapses_in_mesh(lh, units = "raw")
#' # connection strengths inside that region
#' count(lhsyn, body_pre, body_post, name = "weight", sort = TRUE)
#'
#' # just the outputs of some neurons
#' lhns <- mcns_ids("/type:LHAV.*")
#' mcns_synapse_data(details = TRUE) %>%
#'   filter(body_pre %in% lhns) %>%
#'   mcns_synapses_in_mesh(surf = lh, units = "raw")
#' }
mcns_synapses_in_mesh <- function(surf, syn=mcns_synapse_data(details = TRUE),
                                  point=c("pre", "post"),
                                  units=c("nm", "microns", "um", "raw")) {
  point=match.arg(point)
  units=match.arg(units)
  cols=paste0(c("x", "y", "z"), "_", point)
  bb=unname(mcns_xyz(apply(xyzmatrix(surf), 2, range), inunits = units,
                     outunits = "raw"))
  syn <- syn %>%
    dplyr::filter(dplyr::between(.data[[!!cols[1]]], !!bb[1,1], !!bb[2,1]),
                  dplyr::between(.data[[!!cols[2]]], !!bb[1,2], !!bb[2,2]),
                  dplyr::between(.data[[!!cols[3]]], !!bb[1,3], !!bb[2,3])) %>%
    dplyr::collect()
  if(nrow(syn)==0) return(syn)
  # many synapses share a T-bar, so test each position once
  pts=dplyr::distinct(syn, dplyr::across(dplyr::all_of(cols)))
  xyz=mcns_xyz(as.matrix(pts), inunits = "raw", outunits = units)
  dplyr::semi_join(syn, pts[nat::pointsinside(xyz, surf), ], by = cols)
}

find_synapse_file <- function(dir, dataset)
  find_release_file(dir, dataset, paste0("^syn-partners-male-cns-v[0-9.]+-",
                                         "minconf-0\\.5-neurons\\.parquet$"))

.synapses <- new.env(parent = emptyenv())

# One in-memory duckdb connection per session. The parquet file is read by path.
# Body ids and packed positions are all < 2^53 so numeric is safe.
synapse_con <- function() {
  for(pkg in c("duckdb", "DBI", "dbplyr")) check_package_available(pkg)
  con=.synapses$con
  if(is.null(con) || !DBI::dbIsValid(con)) {
    # avoids a message about storing extensions in the home directory
    drv=if("shared_home" %in% names(formals(duckdb::duckdb)))
      duckdb::duckdb(shared_home = FALSE) else duckdb::duckdb()
    con=DBI::dbConnect(drv, bigint = "numeric")
    .synapses$con=con
    reg.finalizer(.synapses, function(e) {
      if(DBI::dbIsValid(e$con)) DBI::dbDisconnect(e$con, shutdown = TRUE)
    }, onexit = TRUE)
  }
  con
}

# How to unpack the positions in the synapse table
synapse_xyz_sql <- c(
  "(xyz_pre & 131071)::INT AS x_pre",
  "((xyz_pre >> 17) & 131071)::INT AS y_pre",
  "(xyz_pre >> 34)::INT AS z_pre",
  "x_pre + dx AS x_post",
  "y_pre + dy AS y_post",
  "z_pre + dz AS z_post")

synapse_table_sql <- function(path, details=TRUE) {
  cols=c("body_pre", "body_post", "primary_post",
         if(details) c(synapse_xyz_sql, "conf_pre", "conf_post"))
  files=paste0("'", gsub("'", "''", path), "'", collapse = ", ")
  sprintf("SELECT %s FROM read_parquet([%s])", paste(cols, collapse = ", "),
          files)
}

synapse_table_dataset <- function(con, path) {
  info=DBI::dbGetQuery(con, sprintf(
    "SELECT decode(value) AS value FROM parquet_kv_metadata('%s')
     WHERE decode(key) = 'dataset'", gsub("'", "''", path)))
  if(nrow(info)!=1)
    stop("This is not a synapse table made for malecns: ", path)
  info$value
}
