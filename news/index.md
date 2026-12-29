# Changelog

## malecns (development version)

- Default dataset is now `male-cns:v1.0.1` (previously `male-cns:v1.0`).
  It has updated metadata, including changes to some cell types, but the
  segmentation and connections are the same. You need this version of
  malecns for neuprint queries, since the public neuprint server no
  longer has `male-cns:v1.0`.
- [`mcns_scene()`](https://natverse.org/malecns/reference/mcns_scene.md)
  now works with the public releases, including the default dataset.
  Previously it gave an error for anything except `CNS`.
- [`mcns_body_annotations()`](https://natverse.org/malecns/reference/mcns_body_annotations.md)
  works with `male-cns:v1.0.1`, but returns annotations for
  `male-cns:v1.0`, since that is what Clio has. Use
  [`mcns_neuprint_meta()`](https://natverse.org/malecns/reference/mcns_neuprint_meta.md)
  for the updated metadata.
- `read_mcns_meshes(type = "small")` now works with the public releases.
- New `malecns.connections` option lets another package supply the
  connectivity used by
  [`mcns_connection_table()`](https://natverse.org/malecns/reference/mcns_connection_table.md)
  and
  [`mcns_cosine_plot()`](https://natverse.org/malecns/reference/mcns_cosine_plot.md).
  The default is unchanged. See
  [`mcns_connection_fun()`](https://natverse.org/malecns/reference/mcns_connection_fun.md).
- The `malecns.connections` option can also be the path to a connection
  table downloaded from <https://male-cns.janelia.org/download/>, or a
  folder with tables for more than one release. Results are the same as
  from neuprint, but large queries are much faster. See
  [`mcns_cached_connections()`](https://natverse.org/malecns/reference/mcns_cached_connections.md).
- New
  [`mcns_download_connections()`](https://natverse.org/malecns/reference/mcns_download_connections.md)
  downloads the connection table for a public release and starts using
  it.
- New
  [`mcns_download_meta()`](https://natverse.org/malecns/reference/mcns_download_connections.md)
  keeps a local copy of the metadata for all neurons in a public
  release.
  [`mcns_neuprint_meta()`](https://natverse.org/malecns/reference/mcns_neuprint_meta.md)
  then uses it, giving faster queries whose results only change when you
  refresh the copy. Partner names and types from a downloaded connection
  table use the same copy. You will be warned if neuprint has something
  newer, which is checked at most once an hour.
- [`mcns_neuprint_meta()`](https://natverse.org/malecns/reference/mcns_neuprint_meta.md)
  and
  [`mcns_connection_table()`](https://natverse.org/malecns/reference/mcns_connection_table.md)
  use these local files, with a warning, when neuprint cannot be
  reached.
- `male-cns:v1.0.1` can now be used without Clio authentication.
- New
  [`mcns_synapse_data()`](https://natverse.org/malecns/reference/mcns_synapse_data.md)
  gives access to every synapse between neurons as a lazy table for use
  with dplyr. This needs a local copy of the synapse table, which you
  can get with
  [`mcns_download_synapses()`](https://natverse.org/malecns/reference/mcns_download_connections.md).
  [`mcns_synapses_in_mesh()`](https://natverse.org/malecns/reference/mcns_synapses_in_mesh.md)
  finds the synapses inside a mesh.

## malecns 0.4.2

- Default dataset is now `male-cns:v1.0`, the public release (previously
  `male-cns:v0.9`). `male-cns:v0.9` is still selectable via
  [`choose_mcns_dataset()`](https://natverse.org/malecns/reference/choose_mcns_dataset.md)
  / [`with_mcns()`](https://natverse.org/malecns/reference/with_mcns.md)
  if you need it.
- `male-cns:v1.0` is now routed through the public neuprint and DVID
  servers (the same hardcoded public path as v0.9), so no Clio
  authentication is required to use it. The Clio-driven branch is
  retained for any future pre-release snapshot.
- Repository moved to `natverse/malecns`; pkgdown site now lives at
  <https://natverse.org/malecns/>. URLs in `DESCRIPTION` and package
  startup messages updated accordingly.

## malecns 0.4.1

- [`mcns_annotate_body()`](https://natverse.org/malecns/reference/mcns_annotate_body.md)
  defaults updated to match
  [`malevnc::manc_annotate_body()`](https://natverse.org/malevnc/reference/manc_annotate_body.html)
  0.4.0. `test` now defaults to `FALSE` (previously `TRUE`, which hit
  the retired Clio test server and produced an error). A new `dry_run`
  argument defaults to `TRUE`, so a bare call previews the POST body
  that would be sent to the production Clio store instead of writing.
  Pass `dry_run = FALSE` to actually write.
- Require `malevnc (>= 0.4.0)`.

## malecns 0.4.0

- Support for the `male-cns:v0.9` dataset.
- Cache static
  [`mcns_neuprint_meta()`](https://natverse.org/malecns/reference/mcns_neuprint_meta.md)
  and [`mcns_ids()`](https://natverse.org/malecns/reference/mcns_ids.md)
  queries.
- Require a newer `neuprintr` for a ~3x speedup in
  [`mcns_neuprint_meta()`](https://natverse.org/malecns/reference/mcns_neuprint_meta.md).
- Updated install instructions and add a README image.

## malecns 0.3.6

- fix plotting transforms and switch to version 2 provided by
  [@schlegelp](https://github.com/schlegelp)

## malecns 0.3.5

- Improved malecns bridging xform + plotting xform by
  [@jefferis](https://github.com/jefferis) in
  <https://github.com/flyconnectome/malecns/pull/30>

**Full Changelog**:
<https://github.com/flyconnectome/malecns/compare/v0.3.4>…v0.3.5

## malecns 0.3.4

- add malecns vnc neuropil surface
- fix soma side test

## malecns 0.3.3

- prefer manc types for ANs + SAs by
  [@jefferis](https://github.com/jefferis) in
  <https://github.com/flyconnectome/malecns/pull/28>
- Give
  [`mcns_somapos()`](https://natverse.org/malecns/reference/mcns_soma_side.md)
  an `as_character` argument (closes
  [\#27](https://github.com/natverse/malecns/issues/27))
- Specify roi args for
  [`mcns_connection_table()`](https://natverse.org/malecns/reference/mcns_connection_table.md)
  (ccfb930b79692fb268243f9b759f8cf360f98476)
- more examples for
  [`mcns_ids()`](https://natverse.org/malecns/reference/mcns_ids.md) &
  [`mcns_neuprint_meta()`](https://natverse.org/malecns/reference/mcns_neuprint_meta.md)
- extra protection against duplicate columns
  (b58f6ca730a3cbac6c7e8c50b804bf1dff65eb50)
  - some functions don’t like these
  - managed to get this with a `fru/dsx` and `fru_dsx` column in clio

**Full Changelog**:
<https://github.com/flyconnectome/malecns/compare/v0.3.2>…v0.3.3

## malecns 0.3.2

- updates to reflect renaming of class field to superclass by
  [@jefferis](https://github.com/jefferis) in
  <https://github.com/flyconnectome/malecns/pull/25>
- fix schema validation error due to format change by
  [@jefferis](https://github.com/jefferis) in
  <https://github.com/flyconnectome/malecns/pull/24>

## malecns 0.3.1

- add
  [`mcns_islatest()`](https://natverse.org/malecns/reference/mcns_islatest.md)
  (dbe8243)
- give
  [`mcns_predict_type()`](https://natverse.org/malecns/reference/mcns_predict_type.md)
  an option to predict/prefer a foreign type e.g.  flywireType (390e1b5)
- move dataset choice to malevnc (ba01be5)
- Updates as malevnc package supports manc:v1.0 by
  [@jefferis](https://github.com/jefferis) in
  <https://github.com/flyconnectome/malecns/pull/15>
- Define malecns groups from manc matches (and use this for clustering)
  by [@jefferis](https://github.com/jefferis) in
  <https://github.com/flyconnectome/malecns/pull/18>
- fix bug introduced by changes in glue v1.8.0 (c30d8a7)
- fix mcns_predict_group_manc when no matched bodyids
  ([\#20](https://github.com/natverse/malecns/issues/20))
- fix: use mcns_ids not manc_ids in mcns_annotate_body (aa252e9)
- fix stop mcns_predict_manc failing when no matches (b3252a1)
- fix: bodyids in mcns_annotate_body must be numeric (957adb34)
- support manc_ids \> 32 bit ints (f8cf90de)
- fix: Pass on … in mcns_neuprint_meta (3c7e72d)
- Update support for recording clio user information (c4951002)
- add cns vnc mesh (5ce3af8, 93f5294)
- harden schema check fn to fix
  [`mcns_annotate_body()`](https://natverse.org/malecns/reference/mcns_annotate_body.md)
  (fc79d2d)

**Full Changelog**:
<https://github.com/flyconnectome/malecns/compare/v0.3.0>…v0.3.1

## malecns 0.3

- add
  [`mcns_cosine_plot()`](https://natverse.org/malecns/reference/mcns_cosine_plot.md)
  for within dataset connectivity clustering (works nicely across
  hemispheres)
- add
  [`mcns_body_annotations()`](https://natverse.org/malecns/reference/mcns_body_annotations.md)
  to get clio annotations (may contain fields not in neuprint;
  immediately visible).
- add
  [`mcns_annotate_body()`](https://natverse.org/malecns/reference/mcns_annotate_body.md)
  to set annotations via clio (now strongly recommended)
- add
  [`mcns_set_dvid_annotations()`](https://natverse.org/malecns/reference/mcns_set_dvid_annotations.md)
  (already deprecated)
- export `export mcns_ids()`
- add
  [`mirror_malecns()`](https://natverse.org/malecns/reference/mirror_malecns.md),
  `mcns_xyz()`,
  [`mcns_somapos()`](https://natverse.org/malecns/reference/mcns_soma_side.md)
- add
  [`mcns_predict_type()`](https://natverse.org/malecns/reference/mcns_predict_type.md)
  to get best guess at cell type across type/instance
- add mcns_predict_type() to get best guess at cell type across
  type/instance
- mcns_dvid_annotations supports an option of adding extra suffix
  columns by [@dokato](https://github.com/dokato) in
  <https://github.com/flyconnectome/malecns/pull/4>
- Display group in connection table results by
  [@jefferis](https://github.com/jefferis) in
  <https://github.com/flyconnectome/malecns/pull/9>
- mcns_annotate_body function added by
  [@dokato](https://github.com/dokato) in
  <https://github.com/flyconnectome/malecns/pull/13>
- Fix/dataset clash by [@jefferis](https://github.com/jefferis) in
  <https://github.com/flyconnectome/malecns/pull/14>

### New Contributors

- @dokato made their first contribution in
  <https://github.com/flyconnectome/malecns/pull/4>

**Full Changelog**:
<https://github.com/flyconnectome/malecns/compare/v0.2.0>…v0.3

## malecns 0.2.0

- Add transforms for malecns and malehb by
  [@jefferis](https://github.com/jefferis) in
  [\#2](https://github.com/natverse/malecns/issues/2)
- fix
  [`read_mcns_meshes()`](https://natverse.org/malecns/reference/read_mcns_meshes.md)
  for static and on the fly meshes
- add
  [`read_mcns_neurons()`](https://natverse.org/malecns/reference/read_mcns_neurons.md)
- add
  [`mcns_dvid_annotations()`](https://natverse.org/malecns/reference/mcns_dvid_annotations.md)
  and
  [`mcns_neuprint_meta()`](https://natverse.org/malecns/reference/mcns_neuprint_meta.md)
- fix
  [`mcns_connection_table()`](https://natverse.org/malecns/reference/mcns_connection_table.md)
- dev: test infrastructure, pkgdown

[Full
Changelog](https://github.com/flyconnectome/malecns/compare/v0.1.2...v0.2.0)

## malecns 0.1.2

- Export and fix `dr_malencs()`.

## malecns 0.1.1

- Added `dr_malencs()` and made package load more forgiving to avoid
  install issues.
- Added a `NEWS.md` file to track changes to the package.

## malecns 0.1.0

- first released version
