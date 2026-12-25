test_that("connection function can be replaced", {
  op <- options(malecns.connections = NULL)
  on.exit(options(op))
  expect_identical(mcns_connection_fun(), neuprintr::neuprint_connection_table)
  options(malecns.connections = "notafunction")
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
