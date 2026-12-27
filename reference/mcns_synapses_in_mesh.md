# Find synapses inside a mesh

Find synapses inside a mesh

## Usage

``` r
mcns_synapses_in_mesh(
  surf,
  syn = mcns_synapse_data(details = TRUE),
  point = c("pre", "post"),
  units = c("nm", "microns", "um", "raw")
)
```

## Arguments

- surf:

  A mesh (`mesh3d` or `hxsurf`).

- syn:

  A table of synapses with positions in 8 nm voxels, normally from
  [`mcns_synapse_data`](https://natverse.org/malecns/reference/mcns_synapse_data.md).
  Filter this first if you only want some neurons.

- point:

  Whether the presynaptic or postsynaptic location must be inside the
  mesh.

- units:

  Units of `surf`. Use `raw` for 8 nm voxels, which includes the meshes
  from
  `neuprintr::`[`neuprint_ROI_mesh`](https://natverse.org/neuprintr/reference/neuprint_ROI_mesh.html).

## Value

A data frame with the rows of `syn` that are inside the mesh.

## Details

Synapses inside the bounding box of the mesh are read into R and then
tested with
`nat::`[`pointsinside`](https://rdrr.io/pkg/nat/man/pointsinside.html).
This is much faster when the natcpp package is installed.

## See also

[`mcns_synapse_data`](https://natverse.org/malecns/reference/mcns_synapse_data.md)

## Examples

``` r
if (FALSE) { # \dontrun{
library(dplyr)
# everything inside the right lateral horn
lh <- neuprintr::neuprint_ROI_mesh("LH(R)", conn = mcns_neuprint())
lhsyn <- mcns_synapses_in_mesh(lh, units = "raw")
# connection strengths inside that region
count(lhsyn, body_pre, body_post, name = "weight", sort = TRUE)

# just the outputs of some neurons
lhns <- mcns_ids("/type:LHAV.*")
mcns_synapse_data(details = TRUE) %>%
  filter(body_pre %in% lhns) %>%
  mcns_synapses_in_mesh(surf = lh, units = "raw")
} # }
```
