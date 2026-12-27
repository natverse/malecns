#' Get the function used to read connectivity
#'
#' @description Normally connectivity comes from neuprint. Set the
#'   \code{malecns.connections} option to read it from somewhere else, either
#'   the path to a downloaded table or folder of tables (see
#'   \code{\link{mcns_cached_connections}}) or a function provided by another
#'   package.
#'
#' @details \code{\link{mcns_connection_table}} and
#'   \code{\link{mcns_cosine_plot}} call this function. Ids, metadata, meshes and
#'   skeletons still come from the active malecns dataset.
#'
#'   A replacement function must accept the arguments \code{ids},
#'   \code{partners}, \code{details}, \code{threshold}, \code{conn},
#'   \code{summary}, \code{roi}, \code{by.roi} and \code{...}. It must return the
#'   same columns as \code{\link[neuprintr]{neuprint_connection_table}} does with
#'   \code{details=TRUE}, and throw an error for any argument that it cannot
#'   honour.
#'
#' @return A function, by default
#'   \code{\link[neuprintr]{neuprint_connection_table}}.
#' @export
#' @seealso \code{\link{mcns_connection_table}},
#'   \code{\link{mcns_cached_connections}}
#' @examples
#' mcns_connection_fun()
mcns_connection_fun <- function() {
  f <- getOption("malecns.connections")
  if(is.null(f)) return(neuprintr::neuprint_connection_table)
  if(is.function(f)) return(f)
  if(!checkmate::test_string(f))
    stop("Option malecns.connections must be a function, a path or NULL")
  connection_file_fun(f)
}

connections_cache <- new.env(parent = emptyenv())
neurons_cache <- new.env(parent = emptyenv())

#' Read connectivity from a downloaded table
#'
#' @description Uses one of the connection weight tables from
#'   \url{https://male-cns.janelia.org/download/} in place of neuprint. The
#'   results are the same, but queries for many neurons are much faster.
#'
#' @details The file to download is
#'   \code{connectome-weights-male-cns-v1.0-minconf-0.5.feather} (about 1 GB).
#'   The easiest way to get it is \code{\link{mcns_download_connections}}. If you
#'   already have a copy, set an option, for example in your \code{.Rprofile}:
#'
#'   \code{options(malecns.connections="/path/to/connectome-weights-male-cns-v1.0-minconf-0.5.feather")}
#'
#'   The option can also be a folder, in which case the table for the dataset
#'   being queried is used, if there is one. You only need to call this function
#'   yourself if you have renamed a file, so that the dataset can no longer be
#'   read from its name.
#'
#'   The table is only used when it can give the same answer as neuprint. A table
#'   for \code{male-cns:v1.0} can also be used for \code{male-cns:v1.0.1}, since
#'   these have the same segmentation and connections. Queries go to neuprint as
#'   usual when they are for a different dataset from the table, use \code{roi}
#'   or \code{by.roi} (the table does not say where connections are) or have
#'   other arguments such as \code{all_segments}.
#'
#'   Neuprint is still needed for ids and metadata, unless you also have a copy
#'   of the metadata (see \code{\link{mcns_download_meta}}). The table also
#'   contains many small fragments, which are dropped using the list of neurons
#'   from that copy or else from neuprint, once per session.
#'
#'   Files with names ending \code{traced-only} or \code{significant-only} are
#'   half the size and will work, but omit partners with a lower tracing status
#'   (typically under 0.5\% of synapses) so results will differ slightly from
#'   neuprint. They are ignored when you give a folder.
#'
#' @param path Path to a feather or parquet file with columns \code{body_pre},
#'   \code{body_post} and \code{weight}, or to a folder containing files with
#'   their original names.
#' @param dataset The dataset that the table comes from, e.g.
#'   \code{"male-cns:v1.0"}. By default this is found from the file name.
#'
#' @return A function suitable for the \code{malecns.connections} option. See
#'   \code{\link{mcns_connection_fun}}.
#' @export
#' @seealso \code{\link{mcns_connection_table}},
#'   \code{\link{mcns_download_connections}}
#' @examples
#' \dontrun{
#' options(malecns.connections=
#'   "~/Downloads/connectome-weights-male-cns-v1.0-minconf-0.5.feather")
#' mcns_connection_table('DNa02', partners = 'out')
#'
#' # a file that has been renamed
#' options(malecns.connections=
#'   mcns_cached_connections("weights.feather", dataset="male-cns:v1.0"))
#'
#' # go back to neuprint
#' options(malecns.connections=NULL)
#' }
mcns_cached_connections <- function(path, dataset=NULL) {
  check_package_available("arrow")
  path=path.expand(path)
  if(!file.exists(path))
    stop("Cannot find connection table: ", path)
  if(dir.exists(path)) {
    if(!is.null(dataset))
      stop("Please give the path to a file, not a folder, to use `dataset`")
    return(cached_connections_dir(path))
  }
  if(is.null(dataset)) {
    version=stringr::str_match(basename(path), "male-cns-(v[0-9.]+[0-9])")[,2]
    if(is.na(version))
      stop("Cannot tell the dataset from the file name. ",
           "Please use mcns_cached_connections() to specify it.")
    dataset=paste0("male-cns:", version)
  }
  tab=arrow::open_dataset(
    path, format = if(grepl("\\.parquet$", path)) "parquet" else "feather")
  missing_cols=setdiff(c("body_pre", "body_post", "weight"), names(tab))
  if(length(missing_cols))
    stop("Connection table lacks columns: ",
         paste(missing_cols, collapse = ", "))

  function(ids, partners=c("inputs", "outputs"), details=TRUE, threshold=1L,
           conn=NULL, summary=FALSE, roi=NULL, by.roi=FALSE, progress=FALSE,
           chunk=TRUE, ...) {
    partners=match.arg(partners)
    if(is.null(conn)) conn=neuprint_or_local()
    usetable=isTRUE(same_segmentation(conn$dataset, dataset)) && is.null(roi) &&
      isFALSE(by.roi) && isTRUE(details) && ...length()==0
    if(!usetable) {
      check_online(conn)
      return(neuprintr::neuprint_connection_table(
        ids, partners = partners, details = details, threshold = threshold,
        conn = conn, summary = summary, roi = roi, by.roi = by.roi,
        progress = progress, chunk = chunk, ...))
    }
    query_connections(tab, ids, partners = partners, threshold = threshold,
                      summary = summary, neurons = mcns_neuron_list(conn))
  }
}

# Use the table for the dataset being queried, if there is one in the folder
cached_connections_dir <- function(dir) {
  function(ids, ..., conn=NULL) {
    if(is.null(conn)) conn=neuprint_or_local()
    path=find_connection_file(dir, conn$dataset)
    if(is.na(path)) check_online(conn)
    fun=if(is.na(path)) neuprintr::neuprint_connection_table else
      connection_file_fun(path)
    fun(ids, ..., conn = conn)
  }
}

# only open each file (or folder) once per session
connection_file_fun <- function(path) {
  if(is.null(connections_cache[[path]]))
    connections_cache[[path]] <- mcns_cached_connections(path)
  connections_cache[[path]]
}

# Prefer the table for this exact version. NA when there is nothing suitable.
find_connection_file <- function(dir, dataset) {
  find_release_file(dir, dataset, paste0("^connectome-weights-male-cns-",
    "v[0-9.]+-minconf-0\\.5\\.(feather|parquet)$"))
}

find_release_file <- function(dir, dataset, pattern) {
  ff=dir(dir, pattern = pattern)
  datasets=paste0("male-cns:", stringr::str_match(ff, "-(v[0-9.]+)-minconf")[,2])
  ok=same_segmentation(datasets, dataset)
  file.path(dir, ff[ok][order(datasets[ok] != dataset)])[1]
}

# The segmentation is the same when only the third part of the version differs
same_segmentation <- function(x, y)
  sub(patch_version, "\\1", x) == sub(patch_version, "\\1", y)

patch_version <- "^(male-cns:v[0-9]+\\.[0-9]+)\\.[0-9]+$"

# Same result as neuprintr::neuprint_connection_table(details=TRUE)
query_connections <- function(tab, ids, partners, threshold, summary, neurons) {
  threshold=checkmate::assert_integer(as.integer(round(threshold)), lower = 1,
                                      len = 1)
  isin=partners=="inputs"
  cols=if(isin) c(bodyid="body_post", partner="body_pre") else
    c(bodyid="body_pre", partner="body_post")
  ids=arrow::Array$create(unique(as.numeric(ids)), type = arrow::int64())
  res <- tab %>%
    dplyr::select(dplyr::all_of(c(cols, "weight"))) %>%
    dplyr::filter(.data$bodyid %in% ids, .data$weight >= threshold) %>%
    dplyr::collect() %>%
    as.data.frame() %>%
    dplyr::mutate(bodyid=as.numeric(.data$bodyid),
                  partner=as.numeric(.data$partner),
                  weight=as.integer(.data$weight),
                  prepost=if(isin) 0 else 1) %>%
    dplyr::inner_join(neurons, by=c("partner"="bodyid")) %>%
    dplyr::arrange(dplyr::desc(.data$weight)) %>%
    dplyr::select("bodyid", "partner", "prepost", "weight", "name", "type")
  # neuprint returns integer ids when they are all small enough
  for(col in c("bodyid", "partner"))
    if(all(res[[col]] <= .Machine$integer.max))
      res[[col]]=as.integer(res[[col]])
  if(!summary) return(res)
  res %>%
    dplyr::add_count(.data$partner, name = "n") %>%
    dplyr::group_by(.data$partner) %>%
    dplyr::mutate(weight=sum(.data$weight)) %>%
    dplyr::ungroup() %>%
    dplyr::distinct(.data$partner, .keep_all = TRUE) %>%
    dplyr::arrange(dplyr::desc(.data$weight)) %>%
    dplyr::select(-"bodyid")
}

# All neurons (i.e. not fragments) in neuprint, from the downloaded metadata if
# available, otherwise fetched once per session
mcns_neuron_list <- function(conn) {
  meta=downloaded_meta_table(conn)
  if(!is.null(meta))
    return(data.frame(bodyid=as.numeric(meta$bodyid), name=meta$name,
                      type=meta$type))
  if(is.null(neurons_cache[[conn$dataset]])) {
    check_online(conn)
    nc=neuprintr::neuprint_fetch_custom(
      "MATCH (n:Neuron) RETURN n.bodyId AS bodyid, n.instance AS name, n.type AS type",
      conn = conn)
    df=neuprintr::neuprint_list2df(nc, return_empty_df = TRUE)
    df$bodyid=as.numeric(df$bodyid)
    neurons_cache[[conn$dataset]]=df
  }
  neurons_cache[[conn$dataset]]
}

# Equivalent of neuprintr::neuprint_cosine_matrix using mcns_connection_table
mcns_cosine_matrix <- function(ids, partners=c("outputs", "inputs"),
                               group=FALSE, groupfun=NULL, threshold=5) {
  partners=match.arg(partners, several.ok = TRUE)
  ids=unique(mcns_ids(ids))
  pcol=if(isFALSE(group)) "partner" else group
  onematrix <- function(p) {
    df=mcns_connection_table(ids, partners = p, moredetails = TRUE,
                             threshold = threshold)
    isin=p=="inputs"
    am <- if(isin)
      coconat::partner_summary2adjacency_matrix(
        df, inputcol = pcol, inputids = groupfun, outputcol = "bodyid",
        outputids = ids, standardise_input = FALSE)
    else
      coconat::partner_summary2adjacency_matrix(
        df, inputcol = "bodyid", inputids = ids, outputcol = pcol,
        outputids = groupfun, standardise_input = FALSE)
    list(cos=coconat::cosine_sim(am, transpose = !isin), w=sum(df$weight))
  }
  res=sapply(partners, onematrix, simplify = FALSE)
  if(length(partners)==1) return(res[[1]]$cos)
  list(cin=res$inputs$cos, cout=res$outputs$cos,
       win=res$inputs$w, wout=res$outputs$w)
}
