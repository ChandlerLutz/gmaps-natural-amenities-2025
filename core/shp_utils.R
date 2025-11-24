## ./shp_utils.R

ipums_key <- keyring::key_get("ipums_api_key")
ipumsr::set_ipums_api_key(ipums_key, save = FALSE)

f_get_nhgis_shp_metadata <- function() {

  box::use(
    data.table[...], magrittr[`%>%`], ipumsr[get_metadata_catalog]
  )
  
  get_metadata_catalog(
    collection = "nhgis", metadata_type = "shapefiles"
  ) %>%
    setDT()

}

f_get_cbsa_shp <- function(year) {

  CLmisc::mkdir_p(here::here("work/f_get_cbsa_shp/"))
  cbsa_shp_file_location <- here::here(
    sprintf("work/f_get_cbsa_shp/cbsa_shp_%s.rds", year)
  )
  cbsa_parquet_file_location <- gsub("\\.rds$", ".parquet", cbsa_shp_file_location)
  if (file.exists(cbsa_shp_file_location))
    return(readRDS(cbsa_shp_file_location))

  box::use(
    data.table[...], magrittr[`%>%`], CLmisc[get_rnhgis_shp, select_by_ref],
    geoarrow[...], arrow[write_parquet], tibble[as_tibble]
  )

  stopifnot(year %in% c(1990, 2000) | year >= 2009)

  yr_tmp <- year
  nhgis_shp_nm <- f_get_nhgis_shp_metadata() %>%
    .[year == c(yr_tmp)
      &
      grepl("^Metropolitan Statistical Area", geographic_level)] %>%
    .[order(extent)] %>%
    ## Choose the last TIGER Lines file with the shp available
    ## as it likely has higher resolution
    .[.N, name]

  if (length(nhgis_shp_nm) == 0)
    stop(sprintf("Error: In `f_get_cbsa_shp()` shapefile not found for year %s",
                 year))
  

  dt_msa_cbsa_shp <- CLmisc::get_rnhgis_shp(shp = nhgis_shp_nm) %>%
    as.data.table()

  if ("NAME" %notin% names(dt_msa_cbsa_shp)) {
    name_var <- names(dt_msa_cbsa_shp) %>% .[grepl("^NAME", .)]
    if (length(name_var) == 0) {
      dt_msa_cbsa_shp <- dt_msa_cbsa_shp[, NAME := "Name Unknown"]
    } else {
      name_var <- name_var[1]
      setnames(dt_msa_cbsa_shp, name_var, "NAME")
    }
  }

  cbsa_code_nm <- names(dt_msa_cbsa_shp) %>% .[grepl("^CBSAFP|^MSACMSA$", .)]
  if (length(cbsa_code_nm) > 1)
    stop("Error: more than one msa/cbsa code column found")

  dt_msa_cbsa_shp <- dt_msa_cbsa_shp %>%
    select_by_ref(c(cbsa_code_nm, "NAME", "geometry")) %>%
    .[, year := yr_tmp] %>%
    setnames(cbsa_code_nm, "GEOID")

  if ("GISJOIN" %notin% names(dt_msa_cbsa_shp))
    dt_msa_cbsa_shp[, GISJOIN := paste0("G", GEOID)]

  dt_msa_cbsa_shp <- dt_msa_cbsa_shp %>%
    setcolorder(c("GISJOIN", "GEOID", "NAME", "year", "geometry"))

  stopifnot(
    names(dt_msa_cbsa_shp) == c("GISJOIN", "GEOID", "NAME", "year", "geometry"),
    class(dt_msa_cbsa_shp$geometry) == c("sfc_MULTIPOLYGON", "sfc")
  )

  saveRDS(dt_msa_cbsa_shp, cbsa_shp_file_location)
  write_parquet(as_tibble(dt_msa_cbsa_shp), cbsa_parquet_file_location)

  return(dt_msa_cbsa_shp)

}

f_get_cnty_shp <- function(year) {

  CLmisc::mkdir_p(here::here("work/f_get_cnty_shp/"))
  cnty_shp_file_location <- here::here(
    sprintf("work/f_get_cnty_shp/cnty_shp_%s.rds", year)
  )
  cnty_parquet_file_location <- gsub("\\.rds$", ".parquet", cnty_shp_file_location)
  if (file.exists(cnty_shp_file_location))
    return(readRDS(cnty_shp_file_location))

  box::use(
    data.table[...], magrittr[`%>%`], CLmisc[get_rnhgis_shp, select_by_ref],
    geoarrow[...], arrow[write_parquet], tibble[as_tibble]
  )

  yr_tmp <- year
  nhgis_shp_nm <- f_get_nhgis_shp_metadata() %>%
    .[geographic_level == "County" & year == c(yr_tmp)] %>%
    .[order(extent)] %>%
    .[.N, name]

  if (length(nhgis_shp_nm) == 0)
    stop(sprintf("Error: In `f_get_cnty_shp()` shapefile not found for year %s", year))

  dt_cnty_shp <- CLmisc::get_rnhgis_shp(shp = nhgis_shp_nm) %>%
    as.data.table() %>%
    .[, GEOID := paste0(substr(GISJOIN, 2, 3), substr(GISJOIN, 5, 7))]

  name_var <- names(dt_cnty_shp) %>% .[grepl("^NAME|^NHGISNAM", .)] %>% .[1]

  dt_cnty_shp <- setnames(dt_cnty_shp, name_var, "NAME")

  dt_cnty_shp <- dt_cnty_shp %>%
    .[, year := c(yr_tmp)] %>%
    select_by_ref(c("GISJOIN", "GEOID", "NAME", "year", "geometry")) %>%
    setcolorder(c("GISJOIN", "GEOID", "NAME", "year", "geometry"))

  stopifnot(
    names(dt_cnty_shp) == c("GISJOIN", "GEOID", "NAME", "year", "geometry"),
    class(dt_cnty_shp$geometry) == c("sfc_MULTIPOLYGON", "sfc")
  )

  saveRDS(dt_cnty_shp, cnty_shp_file_location)
  write_parquet(as_tibble(dt_cnty_shp), cnty_parquet_file_location)

  return(dt_cnty_shp)

}
