# forget earlier checks of the server
reset_checks <- function() {
  for (e in list(server_checks, offline_warnings)) rm(list = ls(e), envir = e)
}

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
  expect_equal(getOption("malecns.connections"), dirname(p))
  suppressMessages(mcns_download_connections("male-cns:v1.0", dir = td))
  # v1.0.1 has the same connections
  p1 <- suppressMessages(mcns_download_connections("male-cns:v1.0.1", dir = td))
  expect_equal(p1, p)
  expect_equal(n, 1)
  suppressMessages(mcns_download_connections("male-cns:v0.9", dir = td))
  expect_equal(n, 2)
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
  # there are no headers, so no checksum, for a local file
  expect_warning(suppressMessages(
    download_file(paste0("file://", src), out)), "no checksum")
  expect_equal(readLines(out), "abc")
  expect_error(suppressMessages(
    download_file(paste0("file://", src, "missing"), paste0(out, "2"))),
    "Download failed")
  expect_false(file.exists(paste0(out, "2")))
})

test_that("download_file continues the right partial file", {
  skip_if_not_installed("curl")
  td <- tempfile("dl")
  dir.create(td)
  on.exit(unlink(td, recursive = TRUE))
  # local files have no checksum
  local_mocked_bindings(check_download = function(...) TRUE)
  src <- file.path(td, "src.txt")
  url <- paste0("file://", src)
  out <- file.path(td, "out.txt")
  other <- file.path(td, "out.txt2.123.part")
  writeLines("other", other)
  cat("abcdefghij", file = src)
  Sys.setFileTime(src, as.POSIXct("2026-01-02 03:04:05", tz = "UTC"))
  part_name <- function() {
    local_mocked_bindings(
      multi_download = function(url, destfile, ...) stop(basename(destfile)),
      .package = "curl")
    msg <- tryCatch(suppressMessages(download_file(url, out)),
                    error = conditionMessage)
    file.path(td, msg)
  }

  # capitals show which part of the file was not downloaded again
  cat("ABCD", file = part_name())
  expect_message(download_file(url, out), "Continuing")
  expect_equal(readLines(out, warn = FALSE), "ABCDefghij")
  expect_equal(as.numeric(file.mtime(out)), as.numeric(file.mtime(src)))
  expect_false(remote_file_newer(url, out))

  # an old partial file is not used when there is a new version
  old <- part_name()
  cat("ABCD", file = old)
  cat("0123456789", file = src)
  expect_true(remote_file_newer(url, out))
  suppressMessages(download_file(url, out))
  expect_equal(readLines(out, warn = FALSE), "0123456789")
  expect_false(file.exists(old))
  expect_true(file.exists(other))
  expect_length(dir(td), 3)

  # different size but the same time
  mtime <- file.mtime(src)
  cat("012345", file = src)
  Sys.setFileTime(src, mtime)
  expect_true(remote_file_newer(url, out))

  # server does not give the size
  local_mocked_bindings(remote_file_info = function(url)
    list(size = NA_real_, modified = mtime, etag = "abc"))
  suppressMessages(download_file(url, out))
  expect_equal(readLines(out, warn = FALSE), "012345")
  expect_false(remote_file_newer(url, out))
})

test_that("a complete partial file is still checked", {
  skip_if_not_installed("curl")
  td <- tempfile("dl")
  dir.create(td)
  on.exit(unlink(td, recursive = TRUE))
  out <- file.path(td, "out.txt")
  part <- paste0(out, ".abc-9.part")
  hash <- "x-goog-hash: crc32c=4waSgw=="
  local_mocked_bindings(remote_file_info = function(url)
    list(size = 9, modified = Sys.time(), etag = "abc", headers = hash))
  cat("123456780", file = part)
  expect_error(download_file("unused", out), "damaged")
  expect_length(dir(td), 0)
  cat("123456789", file = part)
  download_file("unused", out)
  expect_equal(dir(td), "out.txt")
})

test_that("remote_file_newer is quiet when offline", {
  skip_if_not_installed("curl")
  src <- tempfile()
  url <- paste0("file://", src)
  out <- tempfile()
  expect_true(is.na(remote_file_newer(url, out)))
})

test_that("synapse table is only replaced on request", {
  skip_if_not_installed("curl")
  td <- tempfile("dl")
  op <- options(malecns.synapses = NULL)
  on.exit({options(op); unlink(td, recursive = TRUE)})
  n <- 0
  newer <- FALSE
  local_mocked_bindings(
    download_file = function(url, path) {
      n <<- n + 1
      writeLines(url, path)
    },
    remote_file_newer = function(url, path) newer)
  get <- function(...)
    capture_messages(mcns_download_synapses("male-cns:v1.0", dir = td, ...))
  get()
  expect_equal(getOption("malecns.synapses"), normalizePath(td))
  p <- dir(td, full.names = TRUE)
  expect_match(readLines(p), "^https://flyem.mrc.*v1.0.*-neurons.parquet$")
  expect_false(any(grepl("newer", get())))
  get(refresh = TRUE)
  newer <- NA # offline
  expect_false(any(grepl("newer", get())))
  expect_equal(n, 1)
  newer <- TRUE
  expect_true(any(grepl("newer", get())))
  expect_equal(n, 1)
  get(refresh = TRUE)
  expect_equal(n, 2)

  # v1.0.1 has the same segmentation, so uses the v1.0 table
  newer <- FALSE
  get101 <- function(dir)
    suppressMessages(mcns_download_synapses("male-cns:v1.0.1", dir = dir))
  expect_equal(basename(get101(td)), basename(p))
  expect_equal(n, 2)
  unlink(p)
  expect_equal(basename(get101(td)), basename(p))
  expect_equal(n, 3)
})

test_that("downloads are checked by md5 or crc32c", {
  tf <- tempfile()
  on.exit(unlink(tf))
  writeBin(charToRaw("123456789"), tf)
  md5 <- "x-goog-hash: md5=JfnnlDI7RTiF9RgfG2JNCw=="
  crc <- "x-goog-hash: crc32c=4waSgw=="
  bad <- "x-goog-hash: crc32c=AAAAAA=="
  expect_true(check_download(tf, c("HTTP/2 200", crc)))
  expect_false(check_download(tf, bad))
  # md5 is preferred
  expect_true(check_download(tf, c(bad, md5)))
  expect_true(check_download(tf, "X-Goog-Hash: crc32c=AAAAAA==,md5=JfnnlDI7RTiF9RgfG2JNCw=="))
  expect_false(check_download(tf, c(crc, "x-goog-hash: md5=AAAAAAAAAAAAAAAAAAAAAA==")))
  expect_warning(ok <- check_download(tf, "etag: \"abc-24\""), "no checksum")
  expect_true(ok)
})

test_that("downloaded metadata can replace neuprint", {
  td <- tempfile("meta")
  op <- options(malecns.meta = NULL, malecns.dataset = "male-cns:v1.0")
  on.exit({options(op); unlink(td, recursive = TRUE); reset_checks()})
  reset_checks()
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
  expect_warning(suppressMessages(mcns_download_meta(dir = td)),
                 "newer metadata")
  expect_equal(mcns_neuprint_meta(1)$version, "1")
  suppressMessages(mcns_download_meta(dir = td, refresh = TRUE))
  expect_equal(mcns_neuprint_meta(1)$version, "2")
  expect_no_warning(suppressMessages(mcns_download_meta(dir = td)))

  # metadata are only used for the exact version
  v101 <- list(dataset = "male-cns:v1.0.1")
  mod <- "3"
  expect_equal(mcns_neuprint_meta(1, conn = v101)$version, "3")
  suppressMessages(mcns_download_meta("male-cns:v1.0.1", dir = td))
  n <- 0
  expect_equal(mcns_neuprint_meta(1, conn = v101)$version, "3")
  expect_equal(mcns_neuprint_meta(1)$version, "2")
  expect_equal(n, 0)
  options(malecns.meta = p)
  expect_equal(mcns_neuprint_meta(1)$version, "2")
  mcns_neuprint_meta(1, conn = v101)
  mcns_neuprint_meta(1, conn = list(dataset = "cns"))
  expect_equal(n, 2)

  options(malecns.meta = file.path(td, "missing.rds"))
  expect_error(mcns_neuprint_meta(1), "Cannot find metadata file")
})

# A folder with metadata and connections for a tiny dataset
local_copy <- function(td) {
  dir.create(td)
  meta <- data.frame(bodyid = as.character(1:3), type = letters[1:3],
                     name = letters[1:3], superclass = "x", group = 1:3,
                     somaSide = "L")
  for (v in c("v1.0", "v1.0.1")) {
    attr(meta, "dataset") <- paste0("male-cns:", v)
    attr(meta, "last_mod") <- "1"
    saveRDS(meta, meta_file(td, attr(meta, "dataset")))
  }
  arrow::write_ipc_file(
    data.frame(body_pre = 1, body_post = 2:3, weight = 5:6),
    file.path(td, "connectome-weights-male-cns-v1.0-minconf-0.5.feather"))
}

test_that("neuprint is checked for newer metadata once an hour", {
  skip_if_not_installed("arrow")
  td <- tempfile("meta")
  local_copy(td)
  op <- options(malecns.meta = td, malecns.dataset = "male-cns:v1.0")
  on.exit({options(op); unlink(td, recursive = TRUE); reset_checks()})
  reset_checks()
  mod <- "1"
  n <- 0
  local_mocked_bindings(
    mcns_neuprint = function(dataset = "male-cns:v1.0") list(dataset = dataset),
    neuprint_last_mod = function(conn) {
      n <<- n + 1
      if (is.null(mod)) stop("Timeout was reached")
      mod
    })
  local_mocked_bindings(manc_ids = function(ids, ...) ids, .package = "malevnc")
  hour_passes <- function(ds = "male-cns:v1.0") {
    server_checks[[ds]]$time <- Sys.time() - 3601
  }
  expect_no_warning(for (i in 1:3) mcns_neuprint_meta(1))
  expect_equal(n, 1)
  # each dataset has its own check
  mcns_neuprint_meta(1, conn = list(dataset = "male-cns:v1.0.1"))
  mcns_neuprint_meta(1, conn = list(dataset = "male-cns:v1.0.1"))
  expect_equal(n, 2)

  # the copy is still used after a warning, given once for each update
  mod <- "2"
  expect_no_warning(mcns_neuprint_meta(1))
  hour_passes()
  expect_warning(m <- mcns_neuprint_meta(1), "newer metadata for `male-cns:v1.0`")
  expect_equal(m$type, "a")
  hour_passes()
  expect_no_warning(mcns_neuprint_meta(1))
  expect_equal(n, 4)
  mod <- "3"
  hour_passes()
  expect_warning(mcns_neuprint_meta(1), "newer metadata")

  # login still works but the check does not
  mod <- NULL
  hour_passes()
  expect_warning(m <- mcns_neuprint_meta(2), "Unable to check.*\nTimeout")
  expect_equal(m$type, "b")
  expect_no_warning(mcns_neuprint_meta(2))
})

test_that("local files are used when neuprint cannot be reached", {
  skip_if_not_installed("arrow")
  td <- tempfile("meta")
  local_copy(td)
  op <- options(malecns.meta = td, malecns.connections = td,
                malecns.dataset = "male-cns:v1.0")
  on.exit({options(op); unlink(td, recursive = TRUE); reset_checks()})
  reset_checks()
  lost <- function(...) stop("Could not resolve host")
  local_mocked_bindings(neuprint_login = lost, neuprint_fetch = lost,
                        .package = "neuprintr")
  local_mocked_bindings(neuprint_login = lost, .package = "malevnc")

  expect_warning(m <- mcns_neuprint_meta(c(2, 1)),
                 "Unable to connect.*\nCould not resolve host")
  expect_equal(m$type, c("b", "a"))
  # only one warning an hour
  expect_no_warning(df <- mcns_connection_table(1, partners = "out"))
  expect_equal(df$partner, c(3, 2))
  expect_equal(df$superclass, c("x", "x"))
  expect_warning(
    m <- suppressMessages(with_mcns(mcns_neuprint_meta(3),
                                    dataset = "male-cns:v1.0.1")),
    "v1.0.1")
  expect_equal(m$type, "c")
  offline_warnings[["male-cns:v1.0"]] <- Sys.time() - 3601
  expect_warning(suppressMessages(p <- mcns_download_meta(dir = td)),
                 "Unable to connect")
  expect_true(file.exists(p))

  # anything else needs neuprint
  no <- "Local files cannot answer.*\nCould not resolve host"
  expect_error(mcns_neuprint_meta("/type:a.*"), no)
  expect_error(mcns_neuprint_meta(4), no)
  expect_error(mcns_neuprint_meta(1, roiInfo = TRUE), no)
  expect_error(mcns_connection_table("/type:a.*"), no)
  expect_error(mcns_connection_table(1, roi = "GNG"), no)
  options(malecns.connections = NULL)
  expect_error(mcns_connection_table(1), no)
  expect_error(mcns_download_meta(dir = td, refresh = TRUE), "^Could not")
  options(malecns.meta = NULL)
  expect_error(mcns_neuprint_meta(1), "^Could not resolve host")
})
