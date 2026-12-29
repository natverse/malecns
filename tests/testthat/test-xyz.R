test_that("missing locations are handled", {
  expect_equal(mcns_xyz(NA_character_), mcns_xyz(""))
})

test_that("soma positions map to their own bodyids", {
  mm=mcns_neuprint_meta("/LAL04[12]")
  expect_type(mcns_somapos(mm, as_character = TRUE), 'character')

  # the DVID server refuses requests from some networks
  res=try(with_mcns(malevnc:::manc_get(
    "api/node/%s/segmentation/label/58758_21229_37805",
    urlargs=list(getOption("malevnc.rootnode")))), silent = TRUE)
  skip_if(inherits(res, "try-error"),
          paste("DVID server is not available:",
                conditionMessage(attr(res, "condition"))))
  # these should be the same (unless there is a bodyid accident)
  expect_equal(mcns_xyz2bodyid(mcns_somapos(mm, units='raw'), units='raw'),
               mm$bodyid)
})
