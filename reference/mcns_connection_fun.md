# Get the function used to read connectivity

Normally connectivity comes from neuprint. Set the `malecns.connections`
option to read it from somewhere else, either the path to a downloaded
table or folder of tables (see
[`mcns_cached_connections`](https://natverse.org/malecns/reference/mcns_cached_connections.md))
or a function provided by another package.

## Usage

``` r
mcns_connection_fun()
```

## Value

A function, by default
[`neuprint_connection_table`](https://natverse.org/neuprintr/reference/neuprint_connection_table.html).

## Details

[`mcns_connection_table`](https://natverse.org/malecns/reference/mcns_connection_table.md)
and
[`mcns_cosine_plot`](https://natverse.org/malecns/reference/mcns_cosine_plot.md)
call this function. Ids, metadata, meshes and skeletons still come from
the active malecns dataset.

A replacement function must accept the arguments `ids`, `partners`,
`details`, `threshold`, `conn`, `summary`, `roi`, `by.roi` and `...`. It
must return the same columns as
[`neuprint_connection_table`](https://natverse.org/neuprintr/reference/neuprint_connection_table.html)
does with `details=TRUE`, and throw an error for any argument that it
cannot honour.

## See also

[`mcns_connection_table`](https://natverse.org/malecns/reference/mcns_connection_table.md),
[`mcns_cached_connections`](https://natverse.org/malecns/reference/mcns_cached_connections.md)

## Examples

``` r
mcns_connection_fun()
#> function(bodyids,
#>                                       partners = c("inputs", "outputs"),
#>                                       prepost = c("PRE","POST"),
#>                                       roi = NULL,
#>                                       by.roi = FALSE,
#>                                       threshold=1L,
#>                                       summary=FALSE,
#>                                       details=FALSE,
#>                                       superLevel = FALSE,
#>                                       progress = FALSE,
#>                                       dataset = NULL,
#>                                       chunk=TRUE,
#>                                       all_segments = FALSE,
#>                                       conn = NULL,
#>                                       ...){
#>   if(!missing(partners)) {
#>     if(!missing(prepost))
#>       warning("Please specify one of prepost and partners. I will use partners.")
#>     partners <- match.arg(partners)
#>     prepost <- ifelse(partners=='inputs', "PRE","POST")
#>   } else {
#>     prepost <- match.arg(prepost)
#>   }
#>   if(isTRUE(details))
#>     details=c("type", "instance")
#>   conn<-neuprint_login(conn)
#>   dataset <- check_dataset(dataset, conn=conn)
#>   bodyids <- neuprint_ids(bodyids, dataset = dataset, conn = conn)
#> 
#>   threshold=assert_integer(as.integer(round(threshold)), lower = 1, len = 1)
#> 
#>   nP <- length(bodyids)
#>   if(is.numeric(chunk)) {
#>     chunksize=chunk
#>   } else {
#>     # make smaller chunks when progress=T and there aren't so many bodyids
#>     if (chunk ==TRUE)
#>       if(isTRUE(progress))
#>         chunksize=min(20L, ceiling(nP/10))
#>       else
#>         chunksize=20L
#>       else
#>         chunksize=Inf
#>   }
#> 
#>   if(nP>chunksize) {
#>     nchunks=ceiling(nP/chunksize)
#>     chunks=rep(seq_len(nchunks), rep(chunksize, nchunks))[seq_len(nP)]
#>     bodyids <- split(bodyids, chunks)
#>     # if we got here and progress is unset then set it
#>     if(is.null(progress) || is.na(progress)) progress=TRUE
#>     MYPLY <- if(isTRUE(progress)) pbapply::pblapply else lapply
#>     d  = dplyr::bind_rows(MYPLY(bodyids, function(bi) tryCatch(neuprint_connection_table(
#>       bodyids = bi,
#>       prepost = prepost,
#>       roi = roi,
#>       by.roi = by.roi,
#>       threshold = threshold,
#>       details=details,
#>       all_segments=all_segments,
#>       summary = FALSE,
#>       progress = FALSE,
#>       chunk=FALSE,
#>       dataset = dataset, conn = conn, ...),
#>       error = function(e) {warning(e); NULL})))
#>     d <-  d[order(d$weight,decreasing=TRUE),]
#>     rownames(d) <- NULL
#>     if(summary)
#>       d <- summarise_partnerdf(d)
#>     return(d)
#>   }
#> 
#>   if(!is.null(roi)){
#>     roicheck <- neuprint_check_roi(rois=roi, dataset = dataset, conn = conn, superLevel = superLevel , ...)
#>   }
#> 
#>   WITH=glue("WITH {id2json(bodyids)} AS bodyIds UNWIND bodyIds AS bodyId")
#>   MATCH=glue("MATCH (a:`{node}`)-[c:ConnectsTo]->(b:`{node}`)",
#>              node=ifelse(all_segments,"Segment","Neuron"))
#> 
#>   WHERE=sprintf("WHERE %s.bodyId=bodyId %s %s",
#>                 ifelse(prepost=="POST","a","b"),
#>                 ifelse(threshold>1, paste("AND c.weight >= ", threshold), ""),
#>                 ifelse(!is.null(roi)|by.roi,
#>                        "UNWIND keys(apoc.convert.fromJsonMap(c.roiInfo)) AS k",""))
#> 
#>   extrafields <- if(!isFALSE(details)) {
#>     make_extra_fields(details, prepost = prepost)
#>   } else ""
#>   RETURN=sprintf("RETURN a.bodyId AS %s, b.bodyId AS %s, c.weight AS weight %s %s",
#>                  ifelse(prepost=="POST","bodyid","partner"),
#>                  ifelse(prepost=="POST","partner","bodyid"),
#>                  extrafields,
#>                  ifelse(!is.null(roi)|by.roi,", k AS roi, coalesce(apoc.convert.fromJsonMap(c.roiInfo)[k].post,0) AS ROIweight","")
#> 
#>   )
#>   cypher <-paste(WITH, MATCH, WHERE, RETURN)
#> 
#>   nc <-neuprint_fetch_custom(cypher=cypher, conn = conn, dataset = dataset, ...)
#>   ## Filter out the rare cases where PSDs and tbars are in different ROIs (hence post is null)
#>   if(!is.null(roi)|by.roi && length(nc$data)>0){
#>     roicol=match("roi", unlist(nc$columns))
#>     nc$data <- nc$data[sapply(nc$data,function(x) !is.null(x[[roicol]]))]
#>   }
#>   d <- neuprint_list2df(nc, return_empty_df = TRUE)
#>   d$weight <- as.integer(d$weight)
#>   if(nrow(d)==0) {
#>     d$prepost=integer(length = 0L)
#>   } else {
#>     d$prepost <-  ifelse(prepost=="PRE",0,1)
#>   }
#>   if(!is.null(roi)){
#>     d <- d[d$roi%in%roi,]
#>   }
#>   if(by.roi && is.null(roi)){
#>     rois <- neuprint_ROIs(superLevel = superLevel, conn=conn)
#>     d <- d[d$roi%in%rois,]
#>   }
#>   d <-  d[order(d$weight,decreasing=TRUE),]
#>   rownames(d) <- NULL
#>   firstcols=sort(c(colnames(d)[1:3], 'prepost'))
#>   if(!isFALSE(details))
#>     firstcols=c(firstcols, intersect(c("name", "type", details), colnames(d)))
#>   othercols=setdiff(colnames(d), firstcols)
#>   d=d[,c(firstcols, sort(othercols))]
#> 
#>   if(!is.null(roi) && threshold>1)
#>     d=d[d$ROIweight>=threshold,]
#>   d=neuprint_fix_column_types(d, conn=conn, dataset=dataset)
#>   if(summary) summarise_partnerdf(d) else d
#> }
#> <bytecode: 0x5560377e8ee0>
#> <environment: namespace:neuprintr>
```
