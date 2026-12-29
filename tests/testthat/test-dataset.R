test_that("choose_mcns v0.9 returns expected hardcoded options", {
  ops <- choose_mcns("male-cns:v0.9", set = FALSE)
  expect_equal(ops$malevnc.dataset, "male-cns:v0.9")
  expect_equal(ops$malevnc.neuprint, "https://neuprint.janelia.org")
  expect_equal(ops$malevnc.rootnode, "f3969dc575d74e4f922a8966709958c8")
  expect_equal(ops$malevnc.server, "https://emdata-mcns.janelia.org")
})

test_that("choose_mcns v1.0 returns expected hardcoded options", {
  ops <- choose_mcns("male-cns:v1.0", set = FALSE)
  expect_equal(ops$malevnc.dataset, "male-cns:v1.0")
  expect_equal(ops$malevnc.neuprint_dataset, "male-cns:v1.0")
  expect_equal(ops$malevnc.neuprint, "https://neuprint.janelia.org")
  expect_equal(ops$malevnc.rootnode, "f3969dc575d74e4f922a8966709958c8")
  expect_equal(ops$malevnc.server, "https://emdata-mcns.janelia.org")
})

test_that("v1.0.1 can be used without clio", {
  local_mocked_bindings(
    choose_flyem_dataset = function(...) stop("clio was used"),
    .package = "malevnc")
  ops <- choose_mcns("male-cns:v1.0.1", set = FALSE)
  expect_equal(ops$malevnc.neuprint_dataset, "male-cns:v1.0.1")
  v1 <- choose_mcns("male-cns:v1.0", set = FALSE)
  same <- c("malevnc.neuprint", "malevnc.rootnode", "malevnc.server")
  expect_equal(ops[same], v1[same])
  expect_equal(
    suppressMessages(with_mcns(getOption("malecns.dataset"),
                               dataset = "male-cns:v1.0.1")),
    "male-cns:v1.0.1")
})

test_that("can pull body annotations from v1.0 dataset", {
  skip_if_not(has_clio(), "Clio auth is not available")
  res <- with_mcns(
    mcns_body_annotations(query = list(superclass = "descending_neuron")),
    dataset = "male-cns:v1.0"
  )
  expect_s3_class(res, "data.frame")
  expect_gt(nrow(res), 0)
  expect_true("bodyid" %in% names(res))
  expect_true("superclass" %in% names(res))
})

test_that("can pull body annotations from v1.0.1 dataset", {
  skip_if_not(has_clio(), "Clio auth is not available")
  res <- with_mcns(
    mcns_body_annotations(query = list(superclass = "descending_neuron")),
    dataset = "male-cns:v1.0.1"
  )
  expect_s3_class(res, "data.frame")
  expect_gt(nrow(res), 0)
  expect_true("bodyid" %in% names(res))
  expect_true("superclass" %in% names(res))
})

test_that("can pull neuprint metadata from v1.0.1 dataset", {
  res <- with_mcns(
    mcns_neuprint_meta("/LAL04[12]"),
    dataset = "male-cns:v1.0.1"
  )
  expect_s3_class(res, "data.frame")
  expect_gt(nrow(res), 0)
  expect_true("bodyid" %in% names(res))
})

test_that("the default dataset is v1.0.1", {
  op <- options(malecns.dataset = NULL)
  on.exit(options(op))
  expect_equal(choose_mcns(set = FALSE)$malevnc.dataset, "male-cns:v1.0.1")
  suppressMessages(.onLoad())
  expect_equal(getOption("malecns.dataset"), "male-cns:v1.0.1")
  # an earlier choice is kept
  options(malecns.dataset = "male-cns:v1.0")
  suppressMessages(.onLoad())
  expect_equal(getOption("malecns.dataset"), "male-cns:v1.0")
})
