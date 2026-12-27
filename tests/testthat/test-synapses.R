skip_if_not_installed("duckdb")
skip_if_not_installed("dbplyr")

# a small table in the same format as data-raw/synapse-table.R
synapses <- expand.grid(x_pre = c(0, 1000, 131071), y_pre = c(5, 90000),
                        z_pre = c(0, 7, 200000), KEEP.OUT.ATTRS = FALSE)
synapses <- synapses[rep(seq_len(nrow(synapses)), 2), ]
rownames(synapses) <- NULL
synapses$body_pre <- rep(c(10001, 2^40 + 1), length.out = nrow(synapses))
synapses$body_post <- rep(c(10002, 10001, 2^40 + 1), each = 12)
synapses$x_post <- synapses$x_pre + rep(c(-45, 0, 45), 12)
synapses$y_post <- synapses$y_pre + rep(c(3, -5), 18)
synapses$z_post <- synapses$z_pre + seq_len(36)
synapses$primary_post <- rep(c("LH(R)", NA), 18)

synapse_file <- function(synapses, f, dataset = "male-cns:v1.0") {
  con <- synapse_con()
  duckdb::duckdb_register(con, "test_synapses", synapses)
  on.exit(duckdb::duckdb_unregister(con, "test_synapses"))
  DBI::dbExecute(con, sprintf("COPY (
    SELECT (z_pre::BIGINT << 34) | (y_pre::BIGINT << 17) | x_pre::BIGINT AS xyz_pre,
      body_pre::BIGINT AS body_pre, 0.5::FLOAT AS conf_pre,
      (x_post - x_pre)::TINYINT AS dx, (y_post - y_pre)::TINYINT AS dy,
      (z_post - z_pre)::TINYINT AS dz, body_post::BIGINT AS body_post,
      0.75::FLOAT AS conf_post, primary_post
    FROM test_synapses) TO '%s' (FORMAT parquet, KV_METADATA {dataset: '%s'})",
    f, dataset))
  f
}
d <- tempfile("synapses")
dir.create(d)
f <- synapse_file(synapses, file.path(d, "test-neurons.parquet"))

test_that("synapse table", {
  op <- options(malecns.synapses = f, malecns.dataset = "male-cns:v1.0")
  on.exit(options(op))
  syn <- mcns_synapse_data()
  expect_s3_class(syn, "tbl_lazy")
  expect_equal(colnames(syn), c("body_pre", "body_post", "primary_post"))
  expect_equal(as.data.frame(dplyr::collect(syn)),
               synapses[c("body_pre", "body_post", "primary_post")])

  # positions are unpacked correctly, including at the limits
  syn <- mcns_synapse_data(details = TRUE)
  expect_equal(as.data.frame(dplyr::collect(syn))[colnames(synapses)], synapses)
  expect_equal(unique(dplyr::pull(syn, "conf_post")), 0.75)

  # and can be used in filters together with (large) body ids
  res <- syn %>%
    filter(body_pre %in% !!(2^40 + 1), dplyr::between(z_pre, 5, 10),
           x_post > 900) %>%
    dplyr::collect()
  expect_equal(
    as.data.frame(res)[colnames(synapses)],
    subset(synapses, body_pre == 2^40 + 1 & z_pre == 7 & x_post > 900),
    ignore_attr = "row.names")
})

test_that("synapses in mesh", {
  op <- options(malecns.synapses = f, malecns.dataset = "male-cns:v1.0")
  on.exit(options(op))
  # a tetrahedron, so not all points in the bounding box are inside
  raw <- rgl::tmesh3d(
    rbind(c(-1, -1, 2000, -1), c(-1, 100000, -1, -1), c(-1, -1, -1, 30), 1),
    rbind(c(1, 1, 1, 2), c(2, 3, 4, 4), c(3, 4, 2, 3)))
  nm <- raw
  nm$vb[1:3, ] <- nm$vb[1:3, ] * 8
  isin <- function(x, y, z)
    x > -1 & y > -1 & z > -1 & (x + 1) / 2001 + (y + 1) / 100001 + (z + 1) / 31 < 1
  pre <- with(synapses, isin(x_pre, y_pre, z_pre))
  post <- with(synapses, isin(x_post, y_post, z_post))
  expect_false(identical(pre, post))
  inbox <- with(synapses, x_pre <= 2000 & y_pre <= 100000 & z_pre <= 30)
  expect_lt(sum(pre), sum(inbox))

  check <- function(res, expected)
    expect_equal(as.data.frame(res)[colnames(synapses)], synapses[expected, ],
                 ignore_attr = "row.names")
  check(mcns_synapses_in_mesh(nm), pre)
  check(mcns_synapses_in_mesh(raw, units = "raw"), pre)
  check(mcns_synapses_in_mesh(nm, point = "post"), post)
  check(mcns_synapse_data(details = TRUE) %>%
          filter(body_post == 10002) %>%
          mcns_synapses_in_mesh(surf = nm), pre & synapses$body_post == 10002)
  # also works for a normal data frame
  check(mcns_synapses_in_mesh(nm, syn = synapses), pre)

  far <- raw
  far$vb[1, ] <- far$vb[1, ] + 5000
  expect_equal(nrow(mcns_synapses_in_mesh(far, units = "raw")), 0L)
})

test_that("problems with the synapse table", {
  op <- options(malecns.synapses = NULL, malecns.dataset = "male-cns:v1.0")
  on.exit(options(op))
  expect_error(mcns_synapse_data(), "set option malecns.synapses")
  expect_error(mcns_synapse_data(path = tempfile()), "Cannot find")
  expect_error(mcns_synapse_data(path = f, dataset = "male-cns:v0.9"),
               "is for `male-cns:v1.0`")
})

test_that("synapses with fragments", {
  op <- options(malecns.synapses = f, malecns.dataset = "male-cns:v1.0")
  on.exit(options(op))
  expect_error(mcns_synapse_data(all_segments = TRUE),
               "not yet available.*test-fragments.parquet")
  fragments <- synapses[1:10, ]
  fragments$body_post <- 5e9 + 1:10
  synapse_file(fragments, file.path(d, "test-fragments.parquet"))
  on.exit(unlink(file.path(d, "test-fragments.parquet")), add = TRUE)

  expect_equal(nrow(dplyr::collect(mcns_synapse_data())), 36L)
  all <- dplyr::collect(mcns_synapse_data(details = TRUE, all_segments = TRUE))
  expect_equal(as.data.frame(dplyr::arrange(all, body_post > 4e9 & body_post < 6e9)
                             )[colnames(synapses)], rbind(synapses, fragments),
               ignore_attr = "row.names")

  # must be for the same dataset
  synapse_file(fragments, file.path(d, "test-fragments.parquet"), "male-cns:v0.9")
  expect_error(mcns_synapse_data(all_segments = TRUE), "is for `male-cns:v0.9`")
  # cannot tell where the fragments are
  g <- synapse_file(synapses, file.path(d, "renamed.parquet"))
  expect_error(mcns_synapse_data(all_segments = TRUE, path = g), "-neurons.parquet")
})

test_that("synapse table can be chosen from a folder", {
  td <- tempfile("synapses")
  dir.create(td)
  on.exit(unlink(td, recursive = TRUE))
  add <- function(v, i) synapse_file(synapses[i, ], file.path(td, sprintf(
    "syn-partners-male-cns-%s-minconf-0.5-neurons.parquet", v)),
    paste0("male-cns:", v))
  n <- function(v) nrow(dplyr::collect(
    mcns_synapse_data(path = td, dataset = paste0("male-cns:", v))))
  add("v0.9", 1:2)
  expect_error(n("v1.0"), "Cannot find a synapse table for `male-cns:v1.0`")
  add("v1.0", 1:3)
  expect_equal(c(n("v0.9"), n("v1.0"), n("v1.0.1")), c(2, 3, 3))
  add("v1.0.1", 1:4)
  expect_equal(c(n("v1.0"), n("v1.0.1")), c(3, 4))
})
