## ./010-get_cbsa_gmaps_amenity_indices.R

##Clear the workspace
rm(list = ls()) 
suppressWarnings(CLmisc::detach_all_packages())

library(googleway); library(sf); library(tigris); library(data.table); library(magrittr)

utils <- CLmisc::load_module(here::here("core/utils.R"))
shp_utils <- CLmisc::load_module(here::here("core/shp_utils.R"))

tmp <- utils$f_get_cbsa_amenity_demand_index(cbsa_yr = 2023)

nanoparquet::write_parquet(
  tmp,
  here::here("./cbsa_amenity_demand_index_2023.parquet")
)

                           
