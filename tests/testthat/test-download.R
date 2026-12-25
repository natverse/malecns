test_that("files are downloaded once and then used", {
  skip_if_not_installed("curl")
  td <- tempfile("dl")
  op <- options(malecns.connections = NULL)
  on.exit({options(op); unlink(td, recursive = TRUE)})
  n <- 0
  local_mocked_bindings(download_file = function(url, path) {
    n <<- n + 1
    writeLines(url, path)
  })
  expect_message(p <- mcns_download_connections("male-cns:v1.0", dir = td),
                 "Rprofile")
  expect_match(readLines(p), "/v1.0/.*male-cns-v1.0-minconf-0.5.feather$")
  expect_equal(getOption("malecns.connections"), p)
  suppressMessages(mcns_download_connections("male-cns:v1.0", dir = td))
  expect_equal(n, 1)
  expect_error(mcns_download_connections("CNS", dir = td), "public release")
})

test_that("download_file only leaves complete files", {
  skip_if_not_installed("curl")
  td <- tempfile("dl")
  dir.create(td)
  on.exit(unlink(td, recursive = TRUE))
  src <- file.path(td, "src.txt")
  writeLines("abc", src)
  out <- file.path(td, "out.txt")
  suppressMessages(download_file(paste0("file://", src), out))
  expect_equal(readLines(out), "abc")
  expect_error(suppressMessages(
    download_file(paste0("file://", src, "missing"), paste0(out, "2"))),
    "Download failed")
  expect_false(file.exists(paste0(out, "2")))
})

test_that("downloaded metadata can replace neuprint", {
  td <- tempfile("meta")
  op <- options(malecns.meta = NULL, malecns.dataset = "male-cns:v1.0")
  on.exit({options(op); unlink(td, recursive = TRUE)})
  mod <- "1"
  n <- 0
  local_mocked_bindings(
    mcns_neuprint = function(..., dataset = "male-cns:v1.0")
      list(dataset = dataset),
    neuprint_last_mod = function(conn) mod,
    neuprint_meta_raw = function(ids, ...) {
      n <<- n + 1
      if (is.character(ids)) ids <- 1:3
      data.frame(bodyid = as.character(ids), type = letters[ids],
                 name = letters[ids], somaLocation = c("1,2,3", "", "", "")[ids],
                 version = mod)
    })
  local_mocked_bindings(
    manc_ids = function(ids, ...) ids,
    .package = "malevnc")
  suppressMessages(p <- mcns_download_meta(dir = td))
  expect_equal(n, 1)
  m <- mcns_neuprint_meta(c(3, 1, 3))
  expect_equal(m$bodyid, c(3, 1, 3))
  expect_equal(m$type, c("c", "a", "c"))
  expect_equal(m$somaLocation, c("", "1,2,3", ""))
  expect_equal(mcns_neuprint_meta(2)$somaLocation, NA)
  expect_equal(mcns_neuron_list(mcns_neuprint())$type, letters[1:3])
  expect_equal(n, 1)

  # queries that the copy cannot answer
  expect_equal(mcns_neuprint_meta(c(1, 4))$type, c("a", "d"))
  mcns_neuprint_meta(1, roiInfo = TRUE)
  mcns_neuprint_meta(1, conn = list(dataset = "male-cns:v0.9"))
  expect_equal(n, 4)

  # the copy only changes on request
  mod <- "2"
  expect_message(mcns_download_meta(dir = td), "has been updated")
  expect_equal(mcns_neuprint_meta(1)$version, "1")
  suppressMessages(mcns_download_meta(dir = td, refresh = TRUE))
  expect_equal(mcns_neuprint_meta(1)$version, "2")
  msg <- capture_messages(mcns_download_meta(dir = td))
  expect_false(any(grepl("updated", msg)))

  options(malecns.meta = file.path(td, "missing.rds"))
  expect_error(mcns_neuprint_meta(1), "Cannot find metadata file")
})
