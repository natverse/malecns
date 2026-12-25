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
