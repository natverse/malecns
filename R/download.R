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
#'   option shown in the message, for example in your \code{.Rprofile}. The
#'   option contains the folder, so that you can keep files for more than one
#'   release and the right one will be used for the active dataset. It can also
#'   be the path to a single file. Set the option to \code{NULL} to go back to
#'   neuprint.
#'
#'   Connections and synapses are the same for \code{male-cns:v1.0} and
#'   \code{male-cns:v1.0.1}, so you only need the tables for one of them. The
#'   metadata are different, so a copy is only used for the exact version that it
#'   came from.
#'
#'   An interrupted connection or synapse table download will carry on from
#'   where it stopped when you call the function again.
#'   \code{mcns_download_synapses} will tell you if there is a newer version of
#'   the table (based on its size and date) but only replaces your copy when you
#'   use \code{refresh=TRUE}.
#'
#'   Metadata come from neuprint and take about a minute to fetch (10 MB on
#'   disk). Annotations for a release can still be updated in neuprint. Your copy
#'   will not change until you use \code{refresh=TRUE}, but you will get a warning
#'   if there is something newer. This is checked at most once an hour for each
#'   dataset.
#'
#'   Turning a query such as \code{"/type:LC1.*"} into body ids still uses
#'   neuprint. So do queries that the copy cannot answer: those for a different
#'   dataset, for bodies that are not neurons, or with \code{roiInfo=TRUE} or
#'   other extra arguments.
#'
#'   If neuprint cannot be reached, queries for numeric body ids use your local
#'   files with a warning. You need both files for connectivity queries.
#'
#' @param dataset A public release such as \code{"male-cns:v1.0"}. Defaults to
#'   the active dataset, see \code{\link{choose_mcns_dataset}}.
#' @param dir Folder for the file. Defaults to a
#'   \code{rappdirs::\link[rappdirs]{user_data_dir}} for this package.
#'
#' @return The path to the file, invisibly. The \code{malecns.connections},
#'   \code{malecns.meta} or \code{malecns.synapses} option is set to the folder
#'   for the current session.
#' @export
#' @examples
#' \dontrun{
#' mcns_download_connections()
#' mcns_connection_table('DNa02', partners = 'out')
#'
#' f=mcns_download_meta()
#' mcns_neuprint_meta('/type:LC1.*')
#' # when was this copy made?
#' attr(readRDS(f), "downloaded")
#'
#' mcns_download_synapses()
#' mcns_synapse_data()
#' }
mcns_download_connections <- function(
    dataset=getOption("malecns.dataset", default = "male-cns:v1.0.1"),
    dir=NULL) {
  version=release_version(dataset)
  dir=mcns_data_dir(dir)
  path=find_connection_file(dir, dataset)
  if(is.na(path)) {
    f=sprintf("connectome-weights-male-cns-%s-minconf-0.5.feather", version)
    path=file.path(dir, f)
    download_file(sprintf(
      "https://storage.googleapis.com/flyem-male-cns/%s/connectome-data/flat-connectome/%s",
      version, f), path)
  }
  use_file("malecns.connections", path)
}

#' @rdname mcns_download_connections
#' @export
mcns_download_synapses <- function(
    dataset=getOption("malecns.dataset", default = "male-cns:v1.0.1"),
    dir=NULL, refresh=FALSE) {
  # one table for each segmentation, e.g. v1.0 for v1.0.1
  version=release_version(sub(patch_version, "\\1", dataset))
  dir=mcns_data_dir(dir)
  path=find_synapse_file(dir, dataset)
  if(is.na(path))
    path=file.path(dir, sprintf(
      "syn-partners-male-cns-%s-minconf-0.5-neurons.parquet", version))
  url=paste0("https://flyem.mrc-lmb.cam.ac.uk/flyconnectome/malecns/",
             basename(path))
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
    dataset=getOption("malecns.dataset", default = "male-cns:v1.0.1"),
    dir=NULL, refresh=FALSE) {
  path=meta_file(mcns_data_dir(dir), dataset)
  if(refresh || !file.exists(path)) {
    conn=mcns_neuprint(dataset = dataset)
    message("Fetching metadata for all neurons in ", dataset)
    # before the metadata, in case there is an update while they are fetched
    last_mod=neuprint_last_mod(conn)
    meta=with_mcns(neuprint_meta_raw("where:exists(n.bodyId)", conn = conn,
                                     cache = FALSE), dataset = dataset)
    attr(meta, "dataset")=dataset
    attr(meta, "downloaded")=Sys.time()
    attr(meta, "last_mod")=last_mod
    tf=paste0(path, ".part")
    saveRDS(meta, tf)
    file.rename(tf, path)
    rm(list=intersect(path, ls(meta_cache)), envir = meta_cache)
    server_checks[[dataset]]=list(time=Sys.time(), last_mod=last_mod)
  } else {
    # always check when this function is called
    server_checks[[dataset]]=NULL
    check_meta_age(cached_meta(path), neuprint_or_local(dataset, local = TRUE))
  }
  use_file("malecns.meta", path)
}

meta_file <- function(dir, dataset)
  file.path(dir, sprintf("meta-male-cns-%s.rds", release_version(dataset)))

meta_cache <- new.env(parent = emptyenv())

neuprint_last_mod <- function(conn) {
  neuprintr::neuprint_datasets(conn)[[conn$dataset]][["last-mod"]]
}

# When neuprint was last checked for each dataset, and what it said
server_checks <- new.env(parent = emptyenv())

# Time of the last update in neuprint, remembered for an hour. NULL if unknown.
recent_last_mod <- function(conn) {
  if(is_offline(conn)) return(NULL)
  ds=conn$dataset
  checked=as.list(server_checks[[ds]])
  if(!within_hour(checked$time)) {
    checked$last_mod=tryCatch(neuprint_last_mod(conn), error = function(e) {
      warning("Unable to check neuprint for newer metadata, so using the ",
              "local copy for `", ds, "`.\n", conditionMessage(e), call. = FALSE)
      NULL
    })
    checked$time=Sys.time()
    server_checks[[ds]]=checked
  }
  checked$last_mod
}

within_hour <- function(time)
  !is.null(time) && difftime(Sys.time(), time, units = "hours") < 1

# Warn (once for each update) if neuprint is newer than the local copy
check_meta_age <- function(meta, conn) {
  last_mod=recent_last_mod(conn)
  ds=conn$dataset
  if(is.null(last_mod) || identical(last_mod, attr(meta, "last_mod")) ||
     identical(last_mod, server_checks[[ds]]$warned))
    return(invisible())
  server_checks[[ds]]$warned=last_mod
  warning("Neuprint has newer metadata for `", ds, "` than your local copy.\n",
          "Use mcns_download_meta(refresh=TRUE) to update it.", call. = FALSE)
}

# Log in to neuprint. If that fails but there are local metadata for this
# dataset, warn and return an object that only has the name of the dataset.
neuprint_or_local <- function(dataset=NULL, local=NULL) {
  if(is.null(dataset))
    dataset=tolower(getOption("malecns.dataset", default = "male-cns:v1.0.1"))
  tryCatch(mcns_neuprint(dataset = dataset), error = function(e) {
    if(is.null(local)) local=!is.null(local_meta_path(dataset))
    if(!local) stop(e)
    # one warning an hour is enough
    if(!within_hour(offline_warnings[[dataset]])) {
      offline_warnings[[dataset]]=Sys.time()
      warning("Unable to connect to neuprint, so using local files for `",
              dataset, "`.\n", conditionMessage(e), call. = FALSE)
    }
    structure(list(dataset=dataset, error=conditionMessage(e)),
              class="mcns_offline")
  })
}

offline_warnings <- new.env(parent = emptyenv())

is_offline <- function(conn) inherits(conn, "mcns_offline")

# For queries that local files cannot answer
check_online <- function(conn) {
  if(is_offline(conn))
    stop("Local files cannot answer this query and neuprint is not available.\n",
         conn$error, call. = FALSE)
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

# Path to the downloaded copy, or NULL if there isn't one for this dataset
local_meta_path <- function(dataset) {
  path=getOption("malecns.meta")
  if(is.null(path)) return(NULL)
  path=path.expand(path)
  if(dir.exists(path)) {
    if(!grepl("^male-cns:v[0-9.]+$", dataset)) return(NULL)
    path=meta_file(path, dataset)
    if(!file.exists(path)) return(NULL)
  }
  if(identical(attr(cached_meta(path), "dataset"), dataset)) path
}

# The whole downloaded copy, or NULL
downloaded_meta_table <- function(conn) {
  path=local_meta_path(conn$dataset)
  if(is.null(path)) return(NULL)
  meta=cached_meta(path)
  check_meta_age(meta, conn)
  meta
}

# TRUE for e.g. "/type:LC1.*", which only neuprint can turn into ids
is_query <- function(ids)
  is.character(ids) && length(ids)==1 && !grepl("^[0-9]+$", ids)

# Metadata from the downloaded copy, or NULL if that cannot answer the query
downloaded_meta <- function(ids, conn) {
  meta=if(is.null(ids)) NULL else downloaded_meta_table(conn)
  if(is.null(meta)) return(NULL)
  if(is_query(ids)) check_online(conn)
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

# The option is set to the folder so that it also works for other datasets
use_file <- function(option, path) {
  dir=dirname(path)
  op=stats::setNames(list(dir), option)
  options(op)
  message("Using ", path, "\nTo do this in every session, add to your .Rprofile:\n",
          "options(", option, "=", deparse(dir), ")")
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
       etag=if(is.null(etag)) "" else gsub("^W/|\"", "", etag),
       headers=curl::parse_headers(res$headers))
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
  if(isTRUE(file.size(part) != info$size) ||
     !check_download(part, info$headers)) {
    unlink(part)
    stop("The downloaded file is damaged. Please try again.")
  }
  if(!is.na(info$modified)) Sys.setFileTime(part, info$modified)
  file.rename(part, path)
  invisible(path)
}

# Compare a file with the checksums that Google storage gives in its headers.
# Files uploaded in several parts only have a CRC32C.
check_download <- function(path, headers) {
  sums=stringr::str_match_all(
    paste(grep("^x-goog-hash:", headers, ignore.case = TRUE, value = TRUE),
          collapse = " "),
    "(md5|crc32c)=([A-Za-z0-9+/]+=*)")[[1]]
  algo=intersect(c("md5", "crc32c"), sums[,2])[1]
  if(is.na(algo)) {
    warning("The server gave no checksum for ", basename(path),
            " so the download could not be checked.", call. = FALSE)
    return(TRUE)
  }
  expected=jsonlite::base64_dec(sums[match(algo, sums[,2]), 3])
  identical(digest::digest(path, algo = algo, file = TRUE),
            paste(format(expected), collapse = ""))
}
