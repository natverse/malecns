# Lazy access to malecns synapses

Returns a lazy dbplyr table with one row per synapse for use with dplyr
verbs. Nothing is read until you
`dplyr::`[`collect`](https://dplyr.tidyverse.org/reference/compute.html)
the result.

## Usage

``` r
mcns_synapse_data(
  details = FALSE,
  all_segments = FALSE,
  path = getOption("malecns.synapses"),
  dataset = getOption("malecns.dataset", default = "male-cns:v1.0.1")
)
```

## Arguments

- details:

  Whether to add positions and confidence scores.

- all_segments:

  Whether to include synapses with fragments as well as those between
  neurons, as in
  `neuprintr::`[`neuprint_connection_table`](https://natverse.org/neuprintr/reference/neuprint_connection_table.html).

- path:

  Path to the table of synapses between neurons or to a folder
  containing tables for one or more releases.

- dataset:

  The dataset that the table must contain. Defaults to the active
  dataset, see
  [`choose_mcns_dataset`](https://natverse.org/malecns/reference/choose_mcns_dataset.md).
  A table for `male-cns:v1.0` can also be used for `male-cns:v1.0.1`,
  which has the same segmentation.

## Value

A lazy `tbl`. Column names are the same as in the tables from
<https://male-cns.janelia.org/download/>:

- `body_pre,body_post` body ids

- `primary_post` neuropil containing the postsynaptic site

and with `details=TRUE`:

- `x_pre,y_pre,z_pre` position of the T-bar in 8 nm voxels

- `x_post,y_post,z_post` position of the postsynaptic site in 8 nm
  voxels

- `conf_pre,conf_post` confidence scores

## Details

This needs a local table of synapses, which you can get with
[`mcns_download_synapses`](https://natverse.org/malecns/reference/mcns_download_connections.md),
as well as the duckdb and dbplyr packages. The `malecns.synapses` option
records the location of the table. The table is made by
`data-raw/synapse-table.R` in the package source.

As for
[`mcns_connection_table`](https://natverse.org/malecns/reference/mcns_connection_table.md),
by default both partners must be neurons, so counting synapses gives the
same weights. Many output synapses are onto small fragments (70% for one
of the DNa02 neurons). `all_segments=TRUE` includes them, but needs a
second table (ending in `-fragments.parquet`, in the same folder) that
is not yet available for download.

The table is sorted by `body_pre`, so choosing a few presynaptic neurons
is fastest. Positions are packed in the file and calculated when needed,
but you can filter on them just like any other column.

## See also

[`mcns_download_synapses`](https://natverse.org/malecns/reference/mcns_download_connections.md),
[`mcns_synapses_in_mesh`](https://natverse.org/malecns/reference/mcns_synapses_in_mesh.md),
[`mcns_connection_table`](https://natverse.org/malecns/reference/mcns_connection_table.md)

## Examples

``` r
if (FALSE) { # \dontrun{
library(dplyr)
mcns_download_synapses()
# outputs of DNa02 by neuropil
dna02 <- mcns_ids("DNa02")
mcns_synapse_data() %>%
  filter(body_pre %in% dna02) %>%
  count(primary_post, sort = TRUE) %>%
  collect()

# weights are the same as mcns_connection_table(dna02, partners = "outputs")
mcns_synapse_data() %>%
  filter(body_pre %in% dna02) %>%
  count(body_pre, body_post, name = "weight", sort = TRUE) %>%
  collect()
# total number of outputs including those onto fragments
mcns_synapse_data(all_segments = TRUE) %>%
  filter(body_pre %in% dna02) %>%
  count(body_pre) %>%
  collect()

# connection strengths for all T-bars inside a cuboid
mcns_synapse_data(details = TRUE) %>%
  filter(between(x_pre, 40000, 42000), between(y_pre, 30000, 32000),
         between(z_pre, 20000, 22000)) %>%
  count(body_pre, body_post, name = "weight", sort = TRUE) %>%
  collect()
} # }
```
