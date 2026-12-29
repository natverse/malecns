# Fetch neuprint metadata for malecns neurons

Fetch neuprint metadata for malecns neurons

## Usage

``` r
mcns_neuprint_meta(
  ids = NULL,
  conn = NULL,
  roiInfo = FALSE,
  simplify.xyz = TRUE,
  cache = NA,
  ...
)
```

## Arguments

- ids:

  body ids. When missing all bodies known to DVID are returned.

- conn:

  Optional, a
  [`neuprint_connection`](https://natverse.org/neuprintr/reference/neuprint_login.html)
  object, which also specifies the neuPrint server. Defaults to
  [`mcns_neuprint()`](https://natverse.org/malecns/reference/mcns_neuprint.md).
  If neuprint cannot be reached, local files will be used where possible
  (see
  [`mcns_download_meta`](https://natverse.org/malecns/reference/mcns_download_connections.md)).

- roiInfo:

  whether to include the `roiInfo` field detailing synapse numbers in
  different locations. This is omitted by default as it is returned as a
  character vector of unprocessed JSON.

- simplify.xyz:

  Whether to simplify columns containing XYZ locations to a simple
  `"x,y,z"` format rather than a longer form referencing a schema at
  `spatialreference.org`. Defaults to `TRUE`.

- cache:

  whether to cache the query. When `cache=NA` (the default) queries are
  cached for neuprint snapshot versions (but not production datasets).
  See details.

- ...:

  Additional arguments passed to
  [`neuprint_get_meta`](https://natverse.org/neuprintr/reference/neuprint_get_meta.html)

## Value

A data.frame with one row for each (unique) input id and NAs for all
columns except bodyid when neuprint holds no metadata.

## Details

in contrast to
[`manc_neuprint_meta`](https://natverse.org/malevnc/reference/manc_neuprint_meta.html)
we leave bodyids as numeric (doubles) since flyem now guarantee them to
be less than 2^53 i.e. within the range in which doubles can exactly
represent numeric ids.

Repeated queries for a public release are remembered for up to 24 hours
within an R session. To keep a copy of the metadata between sessions,
see
[`mcns_download_meta`](https://natverse.org/malecns/reference/mcns_download_connections.md).

## See also

Other annotations:
[`mcns_body_annotations()`](https://natverse.org/malecns/reference/mcns_body_annotations.md),
[`mcns_dvid_annotations()`](https://natverse.org/malecns/reference/mcns_dvid_annotations.md),
[`mcns_soma_side()`](https://natverse.org/malecns/reference/mcns_soma_side.md)

## Examples

``` r
# \donttest{
library(dplyr)
# fetch metatada for all bodies in neuprint
mnm=mcns_neuprint_meta()
#> Error in expand_dvid_nodes(nodes): Unable to identify some DVID nodes:29c6e23d5dc9493ea8032a875ac1a891
# fetch metadata for all bodies with a somaLocation
mnm.soma=mcns_neuprint_meta("where:exists(n.somaLocation)")

# type or instance present
mnm.ti <- mcns_neuprint_meta('where:exists(n.type) OR exists(n.instance)')

# neurons without a superclass but quite a few synapses
mnm.nc=mcns_neuprint_meta("where:NOT exists(n.superclass) AND n.synweight>2000")
mnm.nc %>% arrange(desc(synweight))
#>       bodyid post pre downstream upstream synweight axonIn dendriteIn axonOut
#> 1     519161 2401 322       2717     2401      5118      0          0       0
#> 2     555297  253 632       4061      253      4314      0          0       0
#> 3     806539  202 447       3169      202      3371      0          0       0
#> 4      73540  332 322       3016      332      3348      0          0       0
#> 5     926152 1134 321       2087     1134      3221      0          0       0
#> 6     956675   55 421       3139       55      3194      0          0       0
#> 7      92244 1753 222       1426     1753      3179      0          0       0
#> 8     942401  351 465       2705      351      3056      0          0       0
#> 9     955927  163 401       2644      163      2807      0          0       0
#> 10    104626   55 318       2732       55      2787      0          0       0
#> 11    559672 1395 247       1385     1395      2780      0          0       0
#> 12    110922   62 267       2640       62      2702      0          0       0
#> 13    114076  150 300       2529      150      2679      0          0       0
#> 14 516174168  128 319       2472      128      2600      0          0       0
#> 15    959135   71 364       2507       71      2578      0          0       0
#> 16    955615  450 382       2109      450      2559      0          0       0
#> 17    118423  101 260       2443      101      2544      0          0       0
#> 18    147605 1180 183       1207     1180      2387      0          0       0
#> 19    956674  868 281       1506      868      2374      0          0       0
#> 20    954995  399 305       1971      399      2370      0          0       0
#> 21    555267   64 289       2300       64      2364      0          0       0
#> 22    210839   70 268       2294       70      2364      0          0       0
#> 23    908376   26 235       2318       26      2344      0          0       0
#> 24    809279  107 279       2117      107      2224      0          0       0
#> 25    810259   74 256       2039       74      2113      0          0       0
#> 26    544325  238 254       1820      238      2058      0          0       0
#> 27    147742  257 204       1790      257      2047      0          0       0
#> 28    903906   52 327       1983       52      2035      0          0       0
#> 29    946550  949 128       1067      949      2016      0          0       0
#>    dendriteOut assignedOlHex1 assignedOlHex2 flywireType group          name
#> 1            0             NA             NA        <NA>    NA KC_L_fragment
#> 2            0             NA             NA        <NA>    NA          <NA>
#> 3            0             NA             NA        <NA>    NA          <NA>
#> 4            0             NA             NA        <NA>    NA          <NA>
#> 5            0             NA             NA        <NA>    NA          <NA>
#> 6            0             NA             NA        <NA>    NA          <NA>
#> 7            0             NA             NA        <NA>    NA          <NA>
#> 8            0             NA             NA        <NA>    NA          <NA>
#> 9            0             NA             NA        <NA>    NA          <NA>
#> 10           0             NA             NA        <NA>    NA          <NA>
#> 11           0             NA             NA        <NA>    NA          <NA>
#> 12           0             NA             NA        <NA>    NA          <NA>
#> 13           0             NA             NA        <NA>    NA          <NA>
#> 14           0             NA             NA        <NA>    NA          <NA>
#> 15           0             NA             NA        <NA>    NA          <NA>
#> 16           0             NA             NA        <NA>    NA          <NA>
#> 17           0             NA             NA        <NA>    NA          <NA>
#> 18           0             NA             NA        <NA>    NA          <NA>
#> 19           0             NA             NA        <NA>    NA          <NA>
#> 20           0             NA             NA        <NA>    NA          <NA>
#> 21           0             NA             NA        <NA>    NA          <NA>
#> 22           0             NA             NA        <NA>    NA          <NA>
#> 23           0             NA             NA        <NA>    NA          <NA>
#> 24           0             NA             NA        <NA>    NA          <NA>
#> 25           0             NA             NA        <NA>    NA          <NA>
#> 26           0             NA             NA        <NA>    NA          <NA>
#> 27           0             NA             NA        <NA>    NA          <NA>
#> 28           0             NA             NA        <NA>    NA          <NA>
#> 29           0             NA             NA        <NA>    NA          <NA>
#>    somaSide      statusLabel superclass type vfbId hemibrainType itoleeHl
#> 1         L           Orphan       <NA> <NA>  <NA>          <NA>     <NA>
#> 2      <NA>           Orphan       <NA> <NA>  <NA>          <NA>     <NA>
#> 3      <NA>  Orphan-artifact       <NA> <NA>  <NA>          <NA>     <NA>
#> 4      <NA>       PRT Orphan       <NA> <NA>  <NA>          <NA>     <NA>
#> 5      <NA>  Orphan-artifact       <NA> <NA>  <NA>          <NA>     <NA>
#> 6      <NA>             <NA>       <NA> <NA>  <NA>          <NA>     <NA>
#> 7      <NA>           Orphan       <NA> <NA>  <NA>          <NA>     <NA>
#> 8      <NA>  Orphan-artifact       <NA> <NA>  <NA>          <NA>     <NA>
#> 9      <NA>             <NA>       <NA> <NA>  <NA>          <NA>     <NA>
#> 10     <NA>           Anchor       <NA> <NA>  <NA>          <NA>     <NA>
#> 11     <NA>           Orphan       <NA> <NA>  <NA>          <NA>     <NA>
#> 12     <NA>           Anchor       <NA> <NA>  <NA>          <NA>     <NA>
#> 13     <NA>           Orphan       <NA> <NA>  <NA>          <NA>     <NA>
#> 14     <NA>       PRT Orphan       <NA> <NA>  <NA>          <NA>     <NA>
#> 15     <NA>             <NA>       <NA> <NA>  <NA>          <NA>     <NA>
#> 16     <NA>             <NA>       <NA> <NA>  <NA>          <NA>     <NA>
#> 17     <NA>           Orphan       <NA> <NA>  <NA>          <NA>     <NA>
#> 18     <NA>           Orphan       <NA> <NA>  <NA>          <NA>     <NA>
#> 19     <NA> Partially traced       <NA> <NA>  <NA>          <NA>     <NA>
#> 20     <NA>             <NA>       <NA> <NA>  <NA>          <NA>     <NA>
#> 21     <NA>           Orphan       <NA> <NA>  <NA>          <NA>     <NA>
#> 22     <NA>       PRT Orphan       <NA> <NA>  <NA>          <NA>     <NA>
#> 23     <NA>  Orphan-artifact       <NA> <NA>  <NA>          <NA>     <NA>
#> 24     <NA>  Orphan-artifact       <NA> <NA>  <NA>          <NA>     <NA>
#> 25     <NA>  Orphan-artifact       <NA> <NA>  <NA>          <NA>     <NA>
#> 26     <NA> RT Hard to trace       <NA> <NA>  <NA>          <NA>     <NA>
#> 27     <NA>           Orphan       <NA> <NA>  <NA>          <NA>     <NA>
#> 28     <NA>  Orphan-artifact       <NA> <NA>  <NA>          <NA>     <NA>
#> 29     <NA>           Orphan       <NA> <NA>  <NA>          <NA>     <NA>
#>    supertype birthtime mancBodyid mancGroup mancType subclass synonyms class
#> 1       <NA>      <NA>         NA        NA     <NA>     <NA>     <NA>  <NA>
#> 2       <NA>      <NA>         NA        NA     <NA>     <NA>     <NA>  <NA>
#> 3       <NA>      <NA>     153319        NA     <NA>     <NA>     <NA>  <NA>
#> 4       <NA>      <NA>         NA        NA     <NA>     <NA>     <NA>  <NA>
#> 5       <NA>      <NA>      11325        NA     <NA>     <NA>     <NA>  <NA>
#> 6       <NA>      <NA>         NA        NA     <NA>     <NA>     <NA>  <NA>
#> 7       <NA>      <NA>         NA        NA     <NA>     <NA>     <NA>  <NA>
#> 8       <NA>      <NA>         NA        NA     <NA>     <NA>     <NA>  <NA>
#> 9       <NA>      <NA>         NA        NA     <NA>     <NA>     <NA>  <NA>
#> 10      <NA>      <NA>         NA        NA     <NA>     <NA>     <NA>  <NA>
#> 11      <NA>      <NA>         NA        NA     <NA>     <NA>     <NA>  <NA>
#> 12      <NA>      <NA>         NA        NA     <NA>     <NA>     <NA>  <NA>
#> 13      <NA>      <NA>         NA        NA     <NA>     <NA>     <NA>  <NA>
#> 14      <NA>      <NA>         NA        NA     <NA>     <NA>     <NA>  <NA>
#> 15      <NA>      <NA>         NA        NA     <NA>     <NA>     <NA>  <NA>
#> 16      <NA>      <NA>         NA        NA     <NA>     <NA>     <NA>  <NA>
#> 17      <NA>      <NA>         NA        NA     <NA>     <NA>     <NA>  <NA>
#> 18      <NA>      <NA>         NA        NA     <NA>     <NA>     <NA>  <NA>
#> 19      <NA>      <NA>         NA        NA     <NA>     <NA>     <NA>  <NA>
#> 20      <NA>      <NA>         NA        NA     <NA>     <NA>     <NA>  <NA>
#> 21      <NA>      <NA>         NA        NA     <NA>     <NA>     <NA>  <NA>
#> 22      <NA>      <NA>         NA        NA     <NA>     <NA>     <NA>  <NA>
#> 23      <NA>      <NA>         NA        NA     <NA>     <NA>     <NA>  <NA>
#> 24      <NA>      <NA>      16226        NA     <NA>     <NA>     <NA>  <NA>
#> 25      <NA>      <NA>      29891        NA     <NA>     <NA>     <NA>  <NA>
#> 26      <NA>      <NA>         NA        NA     <NA>     <NA>     <NA>  <NA>
#> 27      <NA>      <NA>         NA        NA     <NA>     <NA>     <NA>  <NA>
#> 28      <NA>      <NA>         NA        NA     <NA>     <NA>     <NA>  <NA>
#> 29      <NA>      <NA>         NA        NA     <NA>     <NA>     <NA>  <NA>
#>    rootSide somaNeuromere trumanHl dimorphism matchingNotes entryNerve
#> 1      <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 2      <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 3      <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 4      <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 5      <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 6      <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 7      <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 8      <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 9      <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 10     <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 11     <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 12     <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 13     <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 14     <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 15     <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 16     <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 17     <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 18     <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 19     <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 20     <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 21     <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 22     <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 23     <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 24     <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 25     <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 26        R          <NA>     <NA>       <NA>          <NA>       aPhN
#> 27     <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 28     <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#> 29     <NA>          <NA>     <NA>       <NA>          <NA>       <NA>
#>    mancSerial mcnsSerial serialMotif fruDsx exitNerve receptorType somaLocation
#> 1          NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 2          NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 3          NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 4          NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 5          NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 6          NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 7          NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 8          NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 9          NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 10         NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 11         NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 12         NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 13         NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 14         NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 15         NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 16         NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 17         NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 18         NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 19         NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 20         NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 21         NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 22         NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 23         NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 24         NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 25         NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 26         NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 27         NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 28         NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#> 29         NA         NA        <NA>   <NA>      <NA>         <NA>         <NA>
#>    tosomaLocation status totalNtPredictions predictedNtConfidence   predictedNt
#> 1            <NA> Orphan                322             0.6559249          gaba
#> 2            <NA> Orphan                632             0.8826986 acetylcholine
#> 3            <NA> Orphan                447             0.9682413 acetylcholine
#> 4            <NA> Traced                322             0.6700611          gaba
#> 5            <NA> Orphan                321             0.8886508          gaba
#> 6            <NA>   <NA>                421             0.9747359 acetylcholine
#> 7            <NA> Orphan                222             0.8789046          gaba
#> 8            <NA> Orphan                465             0.8518154 acetylcholine
#> 9            <NA>   <NA>                401             0.9723226 acetylcholine
#> 10           <NA> Anchor                318             0.8460507          gaba
#> 11           <NA> Orphan                247             0.5412279          gaba
#> 12           <NA> Anchor                267             0.8841279 acetylcholine
#> 13           <NA> Orphan                300             0.9682583 acetylcholine
#> 14           <NA> Traced                319             0.6037450 acetylcholine
#> 15           <NA>   <NA>                364             0.8917006          gaba
#> 16           <NA>   <NA>                382             0.7437788 acetylcholine
#> 17           <NA> Orphan                260             0.8141996     glutamate
#> 18           <NA> Orphan                183             0.8817557          gaba
#> 19           <NA> Anchor                281             0.9643832 acetylcholine
#> 20           <NA>   <NA>                305             0.9683706 acetylcholine
#> 21           <NA> Orphan                289             0.8532007          gaba
#> 22           <NA> Traced                268             0.8228106 acetylcholine
#> 23           <NA> Orphan                235             0.8041351          gaba
#> 24           <NA> Orphan                279             0.9712674 acetylcholine
#> 25           <NA> Orphan                256             0.8590619          gaba
#> 26           <NA> Traced                254             0.8078946     glutamate
#> 27           <NA> Orphan                204             0.9367133 acetylcholine
#> 28           <NA> Orphan                327             0.9747359 acetylcholine
#> 29           <NA> Orphan                128             0.8357252          gaba
#>    celltypeTotalNtPredictions celltypePredictedNt celltypePredictedNtConfidence
#> 1                         322             unclear                            NA
#> 2                         632             unclear                            NA
#> 3                         447             unclear                            NA
#> 4                         322             unclear                            NA
#> 5                         321             unclear                            NA
#> 6                         421             unclear                            NA
#> 7                         222             unclear                            NA
#> 8                         465             unclear                            NA
#> 9                         401             unclear                            NA
#> 10                        318             unclear                            NA
#> 11                        247             unclear                            NA
#> 12                        267             unclear                            NA
#> 13                        300             unclear                            NA
#> 14                        319             unclear                            NA
#> 15                        364             unclear                            NA
#> 16                        382             unclear                            NA
#> 17                        260             unclear                            NA
#> 18                        183             unclear                            NA
#> 19                        281             unclear                            NA
#> 20                        305             unclear                            NA
#> 21                        289             unclear                            NA
#> 22                        268             unclear                            NA
#> 23                        235             unclear                            NA
#> 24                        279             unclear                            NA
#> 25                        256             unclear                            NA
#> 26                        254             unclear                            NA
#> 27                        204             unclear                            NA
#> 28                        327             unclear                            NA
#> 29                        128             unclear                            NA
#>      consensusNt    voxels  soma
#> 1           gaba 278587841 FALSE
#> 2  acetylcholine 191409375 FALSE
#> 3  acetylcholine 204307113 FALSE
#> 4           gaba 164637153 FALSE
#> 5           gaba 833342245 FALSE
#> 6  acetylcholine 217610342 FALSE
#> 7           gaba 172460933 FALSE
#> 8  acetylcholine 244236620 FALSE
#> 9  acetylcholine 291166682 FALSE
#> 10          gaba 118200619 FALSE
#> 11          gaba 139035186 FALSE
#> 12 acetylcholine 130934995 FALSE
#> 13 acetylcholine 127874261 FALSE
#> 14 acetylcholine 148541348 FALSE
#> 15          gaba 254091464 FALSE
#> 16 acetylcholine 142895359 FALSE
#> 17     glutamate 115617311 FALSE
#> 18          gaba 118445955 FALSE
#> 19 acetylcholine 389656375 FALSE
#> 20 acetylcholine 309045905 FALSE
#> 21          gaba 135641183 FALSE
#> 22 acetylcholine  66258699 FALSE
#> 23          gaba 115459022 FALSE
#> 24 acetylcholine 229596508 FALSE
#> 25          gaba 230638948 FALSE
#> 26     glutamate  93097711 FALSE
#> 27 acetylcholine  88932916 FALSE
#> 28 acetylcholine 176044266 FALSE
#> 29          gaba 129131037 FALSE
# }
library(dplyr)
# Which neurons don't have a superclass, but possibly should
mnm.nsc=mcns_neuprint_meta("where:NOT exists(n.superclass)")
mnm.nsc %>% count(statusLabel)
#>              statusLabel    n
#> 1              0.5assign   11
#> 2                 Anchor  271
#> 3          Hard to trace   65
#> 4                 Leaves  416
#> 5                 Orphan 3457
#> 6        Orphan hotknife  974
#> 7        Orphan-artifact 1936
#> 8           Out of scope 2044
#> 9             PRT Orphan   76
#> 10      Partially traced    9
#> 11 Prelim Roughly traced   17
#> 12      RT Hard to trace    2
#> 13              Reviewed    4
#> 14        Roughly traced    1
#> 15        Sensory Anchor   78
#> 16           Soma Anchor  193
#> 17                  <NA>  171

# neurons that are RT or PRT should probably have a superclass
mnm.nscprt=mcns_neuprint_meta("where:NOT exists(n.superclass) AND n.statusLabel CONTAINS 'Roughly'")
mnm.nscprt %>% count()
#>    n
#> 1 18
```
