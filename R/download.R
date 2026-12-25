#' Download malecns data for faster or repeatable queries
#'
#' @description \code{mcns_download_connections} downloads the table of
#'   connection weights for a public malecns release (about 1 GB) and uses it in
#'   place of neuprint for connectivity queries. See
#'   \code{\link{mcns_cached_connections}} for details.
#'
#' @details You only need to download each file once. In later sessions either
#'   call the same function again, which will use the existing file, or set the
#'   option shown in the message, for example in your \code{.Rprofile}. Set the
#'   option to \code{NULL} to go back to neuprint.
#'
#'   An interrupted connection table download will carry on from where it
#'   stopped when you call the function again.
#'
#' @param dataset A public release such as \code{"male-cns:v1.0"}. Defaults to
#'   the active dataset, see \code{\link{choose_mcns_dataset}}.
#' @param dir Folder for the file. Defaults to a
#'   \code{rappdirs::\link[rappdirs]{user_data_dir}} for this package.
#'
#' @return The path to the file, invisibly. The \code{malecns.connections} or
#'   \code{malecns.meta} option is set to this path for the current session.
#' @export
#' @examples
#' \dontrun{
#' mcns_download_connections()
#' mcns_connection_table('DNa02', partners = 'out')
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

# Resumable download that only creates `path` once it is complete
download_file <- function(url, path) {
  check_package_available("curl")
  part=paste0(path, ".part")
  message("Downloading ", url)
  res=curl::multi_download(url, part, resume = TRUE, timeout = 0)
  if(!isTRUE(res$success) || !res$status_code %in% c(0, 200, 206)) {
    # the partial file cannot be continued
    if(res$status_code %in% c(404, 416)) unlink(part)
    stop("Download failed",
         if(!is.na(res$error)) paste0(": ", res$error)
         else paste0(" (status ", res$status_code, ")"),
         ". Please try again to continue it.")
  }
  # Google storage gives the md5 of the file as its etag
  etag=curl::parse_headers_list(unlist(res$headers))[["etag"]]
  md5=stringr::str_match(if(is.null(etag)) "" else etag, "^\"([0-9a-f]{32})\"$")[,2]
  if(!is.na(md5) && !identical(unname(tools::md5sum(part)), md5)) {
    unlink(part)
    stop("The downloaded file is damaged. Please try again.")
  }
  file.rename(part, path)
  invisible(path)
}
