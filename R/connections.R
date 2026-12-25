#' Get the function used to read connectivity
#'
#' @description Normally connectivity comes from neuprint. Packages that provide
#'   another version of the connectivity for the same neurons can set the
#'   \code{malecns.connections} option to replace it.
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
#' @seealso \code{\link{mcns_connection_table}}
#' @examples
#' mcns_connection_fun()
mcns_connection_fun <- function() {
  f <- getOption("malecns.connections")
  if(is.null(f)) return(neuprintr::neuprint_connection_table)
  if(!is.function(f))
    stop("Option malecns.connections must be a function or NULL")
  f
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
