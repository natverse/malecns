# Read connectivity from a downloaded table

Uses one of the connection weight tables from
<https://male-cns.janelia.org/download/> in place of neuprint. The
results are the same, but queries for many neurons are much faster.

## Usage

``` r
mcns_cached_connections(path, dataset = NULL)
```

## Arguments

- path:

  Path to a feather or parquet file with columns `body_pre`, `body_post`
  and `weight`, or to a folder containing files with their original
  names.

- dataset:

  The dataset that the table comes from, e.g. `"male-cns:v1.0"`. By
  default this is found from the file name.

## Value

A function suitable for the `malecns.connections` option. See
[`mcns_connection_fun`](https://natverse.org/malecns/reference/mcns_connection_fun.md).

## Details

The file to download is
`connectome-weights-male-cns-v1.0-minconf-0.5.feather` (about 1 GB). The
easiest way to get it is
[`mcns_download_connections`](https://natverse.org/malecns/reference/mcns_download_connections.md).
If you already have a copy, set an option, for example in your
`.Rprofile`:

`options(malecns.connections="/path/to/connectome-weights-male-cns-v1.0-minconf-0.5.feather")`

The option can also be a folder, in which case the table for the dataset
being queried is used, if there is one. You only need to call this
function yourself if you have renamed a file, so that the dataset can no
longer be read from its name.

The table is only used when it can give the same answer as neuprint. A
table for `male-cns:v1.0` can also be used for `male-cns:v1.0.1`, since
these have the same segmentation and connections. Queries go to neuprint
as usual when they are for a different dataset from the table, use `roi`
or `by.roi` (the table does not say where connections are) or have other
arguments such as `all_segments`.

Neuprint is still needed for ids and metadata, unless you also have a
copy of the metadata (see
[`mcns_download_meta`](https://natverse.org/malecns/reference/mcns_download_connections.md)).
The table also contains many small fragments, which are dropped using
the list of neurons from that copy or else from neuprint, once per
session.

Files with names ending `traced-only` or `significant-only` are half the
size and will work, but omit partners with a lower tracing status
(typically under 0.5% of synapses) so results will differ slightly from
neuprint. They are ignored when you give a folder.

## See also

[`mcns_connection_table`](https://natverse.org/malecns/reference/mcns_connection_table.md),
[`mcns_download_connections`](https://natverse.org/malecns/reference/mcns_download_connections.md)

## Examples

``` r
if (FALSE) { # \dontrun{
options(malecns.connections=
  "~/Downloads/connectome-weights-male-cns-v1.0-minconf-0.5.feather")
mcns_connection_table('DNa02', partners = 'out')

# a file that has been renamed
options(malecns.connections=
  mcns_cached_connections("weights.feather", dataset="male-cns:v1.0"))

# go back to neuprint
options(malecns.connections=NULL)
} # }
```
