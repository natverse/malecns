test_that("connection function can be replaced", {
  op <- options(malecns.connections = NULL)
  on.exit(options(op))
  expect_identical(mcns_connection_fun(), neuprintr::neuprint_connection_table)
  options(malecns.connections = 1)
  expect_error(mcns_connection_fun(), "must be a function")

  seen <- NULL
  options(malecns.connections = function(ids, partners, ...) {
    seen <<- list(ids = ids, partners = partners, ...)
    data.frame(bodyid = 1, partner = 2, prepost = 0, weight = 3L,
               name = "a", type = "b")
  })
  local_mocked_bindings(
    mcns_ids = function(ids, ...) ids,
    mcns_neuprint = function(...) NULL)
  df <- mcns_connection_table(1, partners = "in", moredetails = FALSE,
                              threshold = 2)
  expect_equal(df$weight, 3L)
  expect_equal(seen$threshold, 2)
  expect_true(seen$details)
})

test_that("downloaded connection table can replace neuprint", {
  skip_if_not_installed("arrow")
  tf <- file.path(tempdir(),
                  "connectome-weights-male-cns-v1.0-minconf-0.5.feather")
  op <- options(malecns.connections = tf)
  on.exit({options(op); unlink(tf)})
  # 99 is a fragment i.e. not in the list of neurons
  arrow::write_ipc_file(
    data.frame(body_pre = c(1, 1, 2, 99, 3), body_post = c(2, 3, 3, 3, 1),
               weight = c(10L, 5L, 7L, 50L, 1L)), tf)
  neurons <- data.frame(bodyid = 1:3, name = c("a_L", "b_L", NA),
                        type = c("a", "b", NA))
  local_mocked_bindings(
    mcns_ids = function(ids, ...) ids,
    mcns_neuron_list = function(...) neurons,
    mcns_neuprint = function(...) list(dataset = "male-cns:v1.0"))
  ct <- function(...) mcns_connection_table(..., moredetails = FALSE)

  expect_equal(
    ct(3, partners = "in"),
    data.frame(bodyid = 3, partner = c(2, 1), prepost = 0, weight = c(7L, 5L),
               name = c("b_L", "a_L"), type = c("b", "a")))
  expect_equal(ct(1, partners = "out")$partner, c(2, 3))
  expect_equal(ct(1, partners = "out", threshold = 6)$partner, 2)
  expect_equal(nrow(ct(2, partners = "out", threshold = 100)), 0)
  sdf <- ct(1:2, partners = "out", summary = TRUE)
  expect_equal(sdf$partner, c(3, 2))
  expect_equal(sdf$weight, c(12L, 10L))
  expect_equal(sdf$n, c(2L, 1L))

  # the segmentation is the same in v1.0.1
  expect_equal(ct(1, partners = "out", conn = list(dataset = "male-cns:v1.0.1")),
               ct(1, partners = "out"))

  # anything the table cannot answer goes to neuprint
  local_mocked_bindings(neuprint_connection_table = function(...) "neuprint",
                        .package = "neuprintr")
  expect_equal(ct(3, partners = "in", roi = "GNG"), "neuprint")
  expect_equal(ct(3, partners = "in", by.roi = TRUE), "neuprint")
  expect_equal(ct(3, partners = "in", all_segments = TRUE), "neuprint")
  expect_equal(ct(3, partners = "in", conn = list(dataset = "male-cns:v0.9")),
               "neuprint")
})

test_that("the right file is chosen from a folder", {
  skip_if_not_installed("arrow")
  td <- tempfile("conn")
  dir.create(td)
  op <- options(malecns.connections = td)
  on.exit({options(op); unlink(td, recursive = TRUE)})
  add <- function(version, weight, suffix = "") {
    f <- sprintf("connectome-weights-male-cns-%s-minconf-0.5%s.feather",
                 version, suffix)
    arrow::write_ipc_file(
      data.frame(body_pre = 1, body_post = 2, weight = weight),
      file.path(td, f))
  }
  local_mocked_bindings(
    mcns_ids = function(ids, ...) ids,
    mcns_neuron_list = function(...) data.frame(bodyid = 1:2, name = "a",
                                                type = "b"),
    mcns_neuprint = function(...) list(dataset = "male-cns:v1.0.1"))
  local_mocked_bindings(
    neuprint_connection_table = function(...) data.frame(weight = 0L),
    .package = "neuprintr")
  w <- function(dataset) {
    mcns_connection_table(1, partners = "out", moredetails = FALSE,
                          conn = list(dataset = dataset))$weight
  }
  add("v1.0.1", 99L, "-traced-only")
  add("v0.9", 9L)
  expect_equal(w("male-cns:v1.0"), 0)
  add("v1.0", 10L)
  expect_equal(w("male-cns:v1.0"), 10)
  expect_equal(w("male-cns:v1.0.1"), 10)
  add("v1.0.1", 11L)
  expect_equal(w("male-cns:v1.0.1"), 11)
  expect_equal(w("male-cns:v1.0"), 10)
  expect_equal(w("male-cns:v0.9"), 9)
  expect_equal(w("male-cns:v1.1"), 0)
  expect_equal(w("cns"), 0)
  expect_error(mcns_cached_connections(td, dataset = "male-cns:v1.0"),
               "not a folder")
})

test_that("connection table files are checked", {
  skip_if_not_installed("arrow")
  tf <- tempfile(fileext = ".feather")
  on.exit(unlink(tf))
  expect_error(mcns_cached_connections(tf), "Cannot find")
  arrow::write_ipc_file(data.frame(body_pre = 1, body_post = 2), tf)
  expect_error(mcns_cached_connections(tf), "Cannot tell the dataset")
  expect_error(mcns_cached_connections(tf, dataset = "male-cns:v1.0"),
               "lacks columns: weight")
})
