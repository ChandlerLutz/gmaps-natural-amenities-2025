## ./utils.R

## gmaps_api <- keyring::key_set("gmaps_amenity_index_key")
gmaps_api_key <- keyring::key_get("gmaps_amenity_index_key")

# Define your keyword groups
amenity_definitions <- list(
  hiking = c("hiking trail", "trailhead", "hiking area"),
  water_amenity = c("public beach", "seashore", "coastline access",
                    "marina", "public boat ramp", "swimming lake", "fishing pier",
                    "waterfall"),
  natural_amenity_recreation = c("ski resort", "ski area", "jet ski", "mountain biking", 
                                 "rock climbing", "zip line", "rafting", "kayaking",
                                 "scuba diving", "surf school"),
  other_viewpoints = c("scenic overlook", "vista point"),
  other_nature = c("nature preserve", "wildlife refuge", "wetlands park", 
                   "bird sanctuary")
)

f_get_amenity_demand <- function(lat, lon, definitions, api_key) {

  box::use(
    data.table[...], googleway[google_places], magrittr[`%>%`]
  )
  
  location_results <- list()
  
  # Loop through each category
  for (cat_name in names(definitions)) {
    
    keywords <- definitions[[cat_name]]
    cat_data_list <- list()
    
    # Sub-loop: Query Google for each keyword
    for (k in keywords) {
      
      res <- google_places(
        location = c(lat, lon),
        keyword = k,
        radius = 50000, 
        ## rankby = "prominence",
        key = api_key
      )
      
      # Check if results exist
      if (length(res$results) > 0 && "user_ratings_total" %in% names(res$results)) {
        
        # Convert to data.table directly
        # We only extract columns that exist to avoid errors
        df <- res$results
        cols_wanted <- c("place_id", "name", "user_ratings_total", "rating")
        cols_present <- intersect(cols_wanted, names(df))
        
        dt <- as.data.table(df[, cols_present, drop = FALSE])
        
        # Ensure columns exist and fill NAs with 0
        if (!"user_ratings_total" %in% names(dt)) dt[, user_ratings_total := 0]
        if (!"rating" %in% names(dt)) dt[, rating := 0]
        
        dt[is.na(user_ratings_total), user_ratings_total := 0]
        dt[is.na(rating), rating := 0]
        
        cat_data_list[[k]] <- dt
      }
      
      Sys.sleep(0.1) 
    }
    
    # Aggregate Data for this Category
    if (length(cat_data_list) > 0) {
      # Combine and Deduplicate
      combined_dt <- rbindlist(cat_data_list, fill = TRUE, use.names = TRUE)
      combined_dt <- unique(combined_dt, by = "place_id")
      
      # Calculate stats
      stats <- data.table(
        category = cat_name,
        total_places_found = nrow(combined_dt),
        total_reviews = sum(combined_dt$user_ratings_total),
        demand_index = sum(combined_dt$user_ratings_total * combined_dt$rating)
      )
      
      location_results[[cat_name]] <- stats
      
    } else {
      # Return zeros
      location_results[[cat_name]] <- data.table(
        category = cat_name,
        total_places_found = 0,
        total_reviews = 0,
        demand_index = 0
      )
    }
  }
  
  full_long_dt <- rbindlist(location_results)
  
  # Add a dummy ID for reshaping
  full_long_dt[, id := 1]
  
  wide_dt <- dcast(
    full_long_dt, 
    id ~ category, 
    value.var = c("total_reviews", "demand_index", "total_places_found"),
    sep = "_"
  )
  
  wide_dt[, id := NULL]
 
  return(wide_dt)
}

f_get_cbsa_amenity_demand_index <- function(cbsa_yr) {

  save_dir <- here::here("work/f_get_cbsa_amenity_demand_index/")
  CLmisc::mkdir_p(save_dir)
  save_file_location <- here::here(
    save_dir,
    sprintf("cbsa_amenity_demand_index_%s.parquet", cbsa_yr)
  )
  if (file.exists(save_file_location)) 
    return(nanoparquet::read_parquet(save_file_location))

  box::use(
    data.table[...], magrittr[`%>%`], CLmisc[load_module, mkdir_p, select_by_ref],
    sf[st_transform, st_centroid, st_coordinates], 
    nanoparquet[write_parquet, read_parquet], tibble[as_tibble]
  )

  shp_utils <- load_module(here::here("core/shp_utils.R"))

  dt_cbsa_shp <- shp_utils$f_get_cbsa_shp(year = cbsa_yr) %>%
    .[, geometry := st_transform(geometry, crs = 5070)] %>%
    .[, centroid := st_centroid(geometry)] %>%
    .[, centroid_wgs84 := st_transform(centroid, crs = 4326)] %>%
    .[, centroid_wgs84_coords := lapply(centroid_wgs84, st_coordinates)] %>%
    .[, centroid_wgs84_lon := sapply(centroid_wgs84_coords, function(x) x[1])] %>%
    .[, centroid_wgs84_lat := sapply(centroid_wgs84_coords, function(x) x[2])]

  save_dir_cbsa_yr <- here::here(save_dir, sprintf("cbsa_%s/", cbsa_yr))
  mkdir_p(save_dir_cbsa_yr)
  f_get_cbsa_amenity_demand <- function(GISJOIN_target) {
    print(GISJOIN_target)

    save_file_location_cbsa <- here::here(
      save_dir_cbsa_yr,
      sprintf("amenity_demand_%s.parquet", GISJOIN_target)
    )
    if (file.exists(save_file_location_cbsa)) 
      return()

    dt_shp_target <- dt_cbsa_shp[GISJOIN == GISJOIN_target]
    dt_amenity_demand <- f_get_amenity_demand(
      lat = dt_shp_target$centroid_wgs84_lat,
      lon = dt_shp_target$centroid_wgs84_lon,
      definitions = amenity_definitions,
      api_key = gmaps_api_key
    )

    dt_amenity_demand <- dt_amenity_demand %>%
      .[, GISJOIN := GISJOIN_target] %>%
      setcolorder("GISJOIN")

    write_parquet(as_tibble(dt_amenity_demand), save_file_location_cbsa)
    return()
    
  }

  tmp <- lapply(dt_cbsa_shp$GISJOIN, f_get_cbsa_amenity_demand)

  dt_out <- list.files(
    path = save_dir_cbsa_yr, pattern = "^amenity_demand_.*\\.parquet$",
    full.names = TRUE
  ) %>%
    lapply(nanoparquet::read_parquet) %>%
    rbindlist(fill = TRUE)

  dt_out <- merge(dt_out, 
                  dt_cbsa_shp[, .(GISJOIN, GEOID, NAME, cbsa_yr = cbsa_yr)],
                  by = "GISJOIN", all.x = TRUE) %>%
    setcolorder(c("GISJOIN", "GEOID", "NAME", "cbsa_yr"))

  nanoparquet::write_parquet(dt_out, save_file_location)
  return(dt_out)
  
}



