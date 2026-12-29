# cut down versions of the scenes for a public release and for production
release_scene <- function() {
  source <- list(subsources = list(mesh = TRUE),
                 url = "precomputed://gs://flyem-male-cns/v1.0/segmentation/clio")
  list(dimensions = list(x = list(8e-9, "m"), y = list(8e-9, "m"),
                         z = list(8e-9, "m")),
       position = c(1, 2, 3),
       layers = list(
         "em-clahe" = list(name = "em-clahe", type = "image", source = "x"),
         "cns-mirror" = list(name = "cns-mirror", type = "segmentation",
                             source = list(url = "precomputed://mirror")),
         "seg-v1.0" = list(name = "seg-v1.0", type = "segmentation",
                           source = source)))
}

production_scene <- function() {
  sc <- release_scene()
  sc$layers[["seg-v1.0"]]$source$url <-
    "dvid://https://emdata.janelia.org/5e616ad5/segmentation?dvid-service=x"
  sc
}

test_that("Clio lookups use the first of the releases with the same segmentation", {
  expect_equal(clio_dataset("male-cns:v1.0.1"), "male-cns:v1.0")
  expect_equal(clio_dataset("male-cns:v1.0"), "male-cns:v1.0")
  expect_equal(clio_dataset("male-cns:v0.9"), "male-cns:v0.9")
  expect_equal(clio_dataset("CNS"), "CNS")

  op <- options(malecns.dataset = "male-cns:v1.0.1",
                malevnc.dataset = "VNC")
  on.exit(options(op), add = TRUE)
  # neuprint still uses the chosen release
  expect_equal(
    with_mcns_clio(c(getOption("malevnc.dataset"),
                     getOption("malevnc.neuprint_dataset"))),
    c("male-cns:v1.0", "male-cns:v1.0.1"))
  expect_equal(getOption("malevnc.dataset"), "VNC")
  # and is restored after an error
  expect_error(with_mcns_clio(stop("oops")), "oops")
  expect_equal(getOption("malevnc.dataset"), "VNC")

  local_mocked_bindings(
    manc_body_annotations = function(...) getOption("malevnc.dataset"),
    manc_dvid_node = function(type) paste(type, getOption("malevnc.dataset")),
    .package = "malevnc")
  expect_equal(mcns_body_annotations(1), "male-cns:v1.0")
  expect_equal(resolve_clio_node("clio"), "clio male-cns:v1.0")
  expect_equal(resolve_clio_node("neutu"), "neutu")
})

test_that("mcns_scene works for public releases", {
  datasets <- character()
  local_mocked_bindings(
    flyem_scene4dataset = function(dataset) {
      datasets <<- c(datasets, dataset)
      release_scene()
    },
    manc_nodespec = function(...) stop("node was used"),
    .package = "malevnc")
  local_mocked_bindings(mcns_ids = function(ids, ...) as.character(ids))

  u <- mcns_scene(c(10360, 10001), dataset = "male-cns:v1.0.1")
  sc <- fafbseg::ngl_decode_scene(u)
  expect_equal(datasets, "male-cns:v1.0")
  expect_equal(unlist(sc$layers[["seg-v1.0"]]$segments), c("10360", "10001"))
  expect_equal(sc$layers[["seg-v1.0"]]$source$url,
               release_scene()$layers[["seg-v1.0"]]$source$url)
  expect_null(sc$layers[["cns-mirror"]]$segments)

  expect_equal(open_mcns(c(80, 160, 240), coords.only = TRUE,
                         dataset = "male-cns:v1.0.1"), "10,20,30")
  expect_equal(datasets[2], "male-cns:v1.0")
})

test_that("mcns_scene still sets the DVID node for production", {
  local_mocked_bindings(
    flyem_scene4dataset = function(dataset) production_scene(),
    manc_nodespec = function(...) "abc123",
    .package = "malevnc")
  local_mocked_bindings(mcns_ids = function(ids, ...) as.character(ids))
  op <- options(malecns.dataset = "male-cns:v1.0.1")
  on.exit(options(op), add = TRUE)

  sc <- fafbseg::ngl_decode_scene(mcns_scene(10360, dataset = "CNS"))
  expect_equal(unlist(sc$layers[["seg-v1.0"]]$segments), "10360")
  expect_match(sc$layers[["seg-v1.0"]]$source$url,
               "janelia.org/abc123/segmentation", fixed = TRUE)
  sc <- fafbseg::ngl_decode_scene(
    mcns_scene(10360, dataset = "CNS", node = NULL))
  expect_match(sc$layers[["seg-v1.0"]]$source$url, "/5e616ad5/", fixed = TRUE)
})

test_that("a scene without a segmentation layer gives an error", {
  sc <- release_scene()
  sc$layers[["seg-v1.0"]] <- NULL
  expect_error(segmentation_layer(sc), "segmentation layer")
})

test_that("small meshes use the DVID server for public releases", {
  local_mocked_bindings(
    flyem_servers4dataset = function(dataset) paste("clio", dataset),
    .package = "malevnc")
  expect_equal(mesh_servers("male-cns:v1.0.1")$dvid,
               "https://emdata-mcns.janelia.org")
  expect_match(mesh_servers("male-cns:v1.0.1")$support, "^https://")
  expect_equal(mesh_servers("CNS"), "clio CNS")
})

test_that("can make a scene for the default dataset", {
  skip_if_not(has_clio(), "Clio auth is not available")
  u <- mcns_scene(10360)
  sc <- fafbseg::ngl_decode_scene(u)
  expect_equal(unlist(sc$layers[[segmentation_layer(sc)]]$segments), "10360")
})
