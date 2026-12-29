# Download malecns data for faster or repeatable queries

`mcns_download_connections` downloads the table of connection weights
for a public malecns release (about 1 GB) and uses it in place of
neuprint for connectivity queries. See
[`mcns_cached_connections`](https://natverse.org/malecns/reference/mcns_cached_connections.md)
for details.

`mcns_download_meta` saves the metadata (types, sides, classes etc) for
every neuron in a public release.
[`mcns_neuprint_meta`](https://natverse.org/malecns/reference/mcns_neuprint_meta.md)
then uses this copy, so that queries are faster and always give the same
answer.

`mcns_download_synapses` downloads a table of every synapse between
neurons in a public release (1.3 GB for `male-cns:v1.0`) for use with
[`mcns_synapse_data`](https://natverse.org/malecns/reference/mcns_synapse_data.md).

## Usage

``` r
mcns_download_connections(
  dataset = getOption("malecns.dataset", default = "male-cns:v1.0.1"),
  dir = NULL
)

mcns_download_synapses(
  dataset = getOption("malecns.dataset", default = "male-cns:v1.0.1"),
  dir = NULL,
  refresh = FALSE
)

mcns_download_meta(
  dataset = getOption("malecns.dataset", default = "male-cns:v1.0.1"),
  dir = NULL,
  refresh = FALSE
)
```

## Arguments

- dataset:

  A public release such as `"male-cns:v1.0"`. Defaults to the active
  dataset, see
  [`choose_mcns_dataset`](https://natverse.org/malecns/reference/choose_mcns_dataset.md).

- dir:

  Folder for the file. Defaults to a
  `rappdirs::`[`user_data_dir`](https://rappdirs.r-lib.org/reference/user_data_dir.html)
  for this package.

- refresh:

  Whether to replace an existing copy with the latest version.

## Value

The path to the file, invisibly. The `malecns.connections`,
`malecns.meta` or `malecns.synapses` option is set to the folder for the
current session.

## Details

You only need to download each file once. In later sessions either call
the same function again, which will use the existing file, or set the
option shown in the message, for example in your `.Rprofile`. The option
contains the folder, so that you can keep files for more than one
release and the right one will be used for the active dataset. It can
also be the path to a single file. Set the option to `NULL` to go back
to neuprint.

Connections and synapses are the same for `male-cns:v1.0` and
`male-cns:v1.0.1`, so you only need the tables for one of them. The
metadata are different, so a copy is only used for the exact version
that it came from.

An interrupted connection or synapse table download will carry on from
where it stopped when you call the function again.
`mcns_download_synapses` will tell you if there is a newer version of
the table (based on its size and date) but only replaces your copy when
you use `refresh=TRUE`.

Metadata come from neuprint and take about a minute to fetch (10 MB on
disk). Annotations for a release can still be updated in neuprint. Your
copy will not change until you use `refresh=TRUE`, but you will get a
warning if there is something newer. This is checked at most once an
hour for each dataset.

Turning a query such as `"/type:LC1.*"` into body ids still uses
neuprint. So do queries that the copy cannot answer: those for a
different dataset, for bodies that are not neurons, or with
`roiInfo=TRUE` or other extra arguments.

If neuprint cannot be reached, queries for numeric body ids use your
local files with a warning. You need both files for connectivity
queries.

## Examples

``` r
if (FALSE) { # \dontrun{
mcns_download_connections()
mcns_connection_table('DNa02', partners = 'out')

f=mcns_download_meta()
mcns_neuprint_meta('/type:LC1.*')
# when was this copy made?
attr(readRDS(f), "downloaded")

mcns_download_synapses()
mcns_synapse_data()
} # }
```
