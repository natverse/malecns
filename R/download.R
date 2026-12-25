#' Download malecns data for faster or repeatable queries
#'
#' @description \code{mcns_download_connections} downloads the table of
#'   connection weights for a public malecns release (about 1 GB) and uses it in
#'   place of neuprint for connectivity queries. See
#'   \code{\link{mcns_cached_connections}} for details.
#'
#'   \code{mcns_download_meta} saves the metadata (types, sides, classes etc) for
#'   every neuron in a public release. \code{\link{mcns_neuprint_meta}} then
#'   uses this copy, so that queries are faster and always give the same answer.
#'
#'   \code{mcns_download_synapses} downloads a table of every synapse between
#'   neurons in a public release (1.3 GB for \code{male-cns:v1.0}) for use with
#'   \code{\link{mcns_synapse_data}}.
#'
#' @details You only need to download each file once. In later sessions either
#'   call the same function again, which will use the existing file, or set the
#'   option shown in the message, for example in your \code{.Rprofile}. Set the
#'   option to \code{NULL} to go back to neuprint.
#'
#'   An interrupted connection or synapse table download will carry on from
#'   where it stopped when you call the function again.
#'   \code{mcns_download_synapses} will tell you if there is a newer version of
#'   the table (based on its size and date) but only replaces your copy when you
#'   use \code{refresh=TRUE}.
#'
#'   Metadata come from neuprint and take about a minute to fetch (10 MB on
#'   disk). Annotations for a release can still be updated in neuprint. Your copy
#'   will not change until you use \code{refresh=TRUE}, but calling
#'   \code{mcns_download_meta} will tell you if there is something newer. Turning a
#'   query such as \code{"/type:LC1.*"} into body ids still uses neuprint. So do
#'   queries that the copy cannot answer: those for a different dataset, for
#'   bodies that are not neurons, or with \code{roiInfo=TRUE} or other extra
#'   arguments.
#'
#' @param dataset A public release such as \code{"male-cns:v1.0"}. Defaults to
#'   the active dataset, see \code{\link{choose_mcns_dataset}}.
#' @param dir Folder for the file. Defaults to a
#'   \code{rappdirs::\link[rappdirs]{user_data_dir}} for this package.
#'
#' @return The path to the file, invisibly. The \code{malecns.connections},
#'   \code{malecns.meta} or \code{malecns.synapses} option is set to this path
#'   for the current session.
#' @export
#' @examples
#' \dontrun{
#' mcns_download_connections()
#' mcns_connection_table('DNa02', partners = 'out')
#'
#' mcns_download_meta()
#' mcns_neuprint_meta('/type:LC1.*')
#' # when was this copy made?
#' attr(readRDS(getOption("malecns.meta")), "downloaded")
#'
#' mcns_download_synapses()
#' mcns_synapse_data()
#' }
mcns_download_connections <- function(
    dataset=getOption("malecns.dataset", default = "male-cns:v1.0"),
    dir=NULL) {
  version=release_version(dataset)
  f=sprintf("connectome-weights-male-cns-%s-minconf-0.5.feather", version)
  path=file.path(mcns_data_dir(dir), f)
  if(!file.exists(path))
    download_file(sprintf(
      "https://storage.googleapis.com/flyem-male-cns/%s/connectome-data/flat-connectome/%s",
      version, f), path)
  use_file("malecns.connections", path)
}

#' @rdname mcns_download_connections
#' @export
mcns_download_synapses <- function(
    dataset=getOption("malecns.dataset", default = "male-cns:v1.0"),
    dir=NULL, refresh=FALSE) {
  version=release_version(dataset)
  f=sprintf("syn-partners-male-cns-%s-minconf-0.5-neurons.parquet", version)
  url=paste0("https://flyem.mrc-lmb.cam.ac.uk/flyconnectome/malecns/", f)
  path=file.path(mcns_data_dir(dir), f)
  if(!file.exists(path) || (refresh && !isFALSE(remote_file_newer(url, path))))
    download_file(url, path)
  else if(!refresh && isTRUE(remote_file_newer(url, path)))
    message("There is a newer version of the synapse table. ",
            "Use refresh=TRUE to download it.")
  use_file("malecns.synapses", path)
}

#' @param refresh Whether to replace an existing copy with the latest version.
#' @rdname mcns_download_connections
#' @export
mcns_download_meta <- function(
    dataset=getOption("malecns.dataset", default = "male-cns:v1.0"),
    dir=NULL, refresh=FALSE) {
  version=release_version(dataset)
  path=file.path(mcns_data_dir(dir), sprintf("meta-male-cns-%s.rds", version))
  conn=mcns_neuprint(dataset = dataset)
  if(refresh || !file.exists(path)) {
    message("Fetching metadata for all neurons in ", dataset)
    meta=with_mcns(neuprint_meta_raw("where:exists(n.bodyId)", conn = conn,
                                     cache = FALSE), dataset = dataset)
    attr(meta, "dataset")=dataset
    attr(meta, "downloaded")=Sys.time()
    attr(meta, "last_mod")=neuprint_last_mod(conn)
    tf=paste0(path, ".part")
    saveRDS(meta, tf)
    file.rename(tf, path)
    rm(list=intersect(path, ls(meta_cache)), envir = meta_cache)
  } else {
    last_mod=try(neuprint_last_mod(conn), silent = TRUE)
    if(is.character(last_mod) && !inherits(last_mod, "try-error") &&
       !identical(last_mod, attr(cached_meta(path), "last_mod")))
      message("Neuprint has been updated since this copy was made. ",
              "Use refresh=TRUE to replace it.")
  }
  use_file("malecns.meta", path)
}

meta_cache <- new.env(parent = emptyenv())

neuprint_last_mod <- function(conn) {
  neuprintr::neuprint_datasets(conn)[[conn$dataset]][["last-mod"]]
}

# read each file once per session
cached_meta <- function(path) {
  if(is.null(meta_cache[[path]])) {
    if(!file.exists(path))
      stop("Cannot find metadata file: ", path,
           "\nPlease check option malecns.meta or use mcns_download_meta()")
    meta_cache[[path]]=readRDS(path)
  }
  meta_cache[[path]]
}

# The whole downloaded copy, or NULL if there isn't one for this dataset
downloaded_meta_table <- function(conn) {
  path=getOption("malecns.meta")
  if(is.null(path)) return(NULL)
  meta=cached_meta(path.expand(path))
  if(identical(attr(meta, "dataset"), conn$dataset)) meta
}

# Metadata from the downloaded copy, or NULL if that cannot answer the query
downloaded_meta <- function(ids, conn) {
  meta=if(is.null(ids)) NULL else downloaded_meta_table(conn)
  if(is.null(meta)) return(NULL)
  ids=with_mcns(malevnc::manc_ids(ids, integer64 = TRUE, conn = conn))
  rows=match(as.character(ids), meta$bodyid)
  if(anyNA(rows)) return(NULL)
  res=meta[rows, , drop=FALSE]
  rownames(res)=NULL
  # neuprint gives missing locations as "" unless the whole column is empty
  for(col in grep("Location$", colnames(res), value = TRUE))
    if(all(res[[col]] %in% c("", NA))) res[[col]]=NA
  for(a in c("dataset", "downloaded", "last_mod")) attr(res, a)=NULL
  res
}

# "v1.0" for "male-cns:v1.0"; an error for anything but a release
release_version <- function(dataset) {
  version=stringr::str_match(dataset, "^male-cns:(v[0-9.]+)$")[,2]
  if(is.na(version))
    stop("`", dataset, "` is not a public release such as `male-cns:v1.0`")
  version
}

mcns_data_dir <- function(dir=NULL) {
  if(is.null(dir)) {
    check_package_available("rappdirs")
    dir=rappdirs::user_data_dir("R/malecns")
  }
  if(!dir.exists(dir)) dir.create(dir, recursive = TRUE)
  normalizePath(dir)
}

use_file <- function(option, path) {
  op=stats::setNames(list(path), option)
  options(op)
  message("Using ", path, "\nTo do this in every session, add to your .Rprofile:\n",
          "options(", option, "=", deparse(path), ")")
  invisible(path)
}

# Size, time and version (etag) of a remote file without downloading it.
# accept_encoding stops servers from compressing the file as they send it, since
# then we would not know the size and could not continue partial downloads.
remote_file_info <- function(url) {
  h=curl::new_handle(nobody = TRUE, filetime = TRUE, failonerror = TRUE,
                     accept_encoding = "identity", connecttimeout = 10)
  res=curl::curl_fetch_memory(url, handle = h)
  headers=curl::parse_headers_list(res$headers)
  etag=headers[["etag"]]
  size=headers[["content-length"]]
  list(size=if(is.null(size)) NA_real_ else as.numeric(size),
       modified=res$modified,
       etag=if(is.null(etag)) "" else gsub("^W/|\"", "", etag))
}

# Is there a newer version of a file? NA if we cannot tell e.g. when offline
remote_file_newer <- function(url, path) {
  info=tryCatch(remote_file_info(url), error = function(e) NULL)
  if(is.null(info)) return(NA)
  # allow for file systems with coarse times
  isTRUE(info$size != file.size(path)) ||
    isTRUE(info$modified > file.mtime(path) + 2)
}

# Resumable download that only creates `path` once it is complete. `path` will
# have the same modification time as the remote file.
download_file <- function(url, path) {
  check_package_available("curl")
  info=tryCatch(remote_file_info(url), error = function(e)
    stop("Download failed: ", conditionMessage(e), call. = FALSE))
  # name partial files by version so that we never join two different ones
  version=c(if(nzchar(info$etag)) info$etag else as.numeric(info$modified),
            info$size)
  part=paste0(path, ".", gsub("[^A-Za-z0-9]+", "-",
                              paste(version, collapse = "-")), ".part")
  parts=list.files(dirname(path), full.names = TRUE)
  parts=parts[startsWith(basename(parts), paste0(basename(path), ".")) &
                endsWith(parts, ".part")]
  unlink(parts[basename(parts) != basename(part)])

  done=if(file.exists(part)) file.size(part) else 0
  if(!isTRUE(done == info$size)) {
    message(if(done > 0) "Continuing download of " else "Downloading ", url,
            if(!is.na(info$size)) sprintf(" (%.0f MB)", (info$size-done)/1e6))
    res=curl::multi_download(url, part, resume = TRUE, timeout = 0,
                             accept_encoding = "identity", failonerror = TRUE)
    if(!isTRUE(res$success))
      stop("Download failed", if(!is.na(res$error)) paste0(": ", res$error),
           ". Please try again to continue it.")
  }
  # Google storage gives the md5 of the file as its etag
  if(isTRUE(file.size(part) != info$size) ||
     (grepl("^[0-9a-f]{32}$", info$etag) &&
      !identical(unname(tools::md5sum(part)), info$etag))) {
    unlink(part)
    stop("The downloaded file is damaged. Please try again.")
  }
  if(!is.na(info$modified)) Sys.setFileTime(part, info$modified)
  file.rename(part, path)
  invisible(path)
}
