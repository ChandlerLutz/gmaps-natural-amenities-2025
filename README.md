# Natural Amenity Demand Index (ADI)

This repository contains the methodology and R code to construct the **Amenity Demand Index (ADI)**. This index proxies the demand-side valuation of natural amenities in housing and land-use models by aggregating visitation volume and perceived quality using the Google Places API.

## Methodology

### The Amenity Demand Index

To distinguish between physical land constraints (supply-side) and recreational value (demand-side), we calculate an index for each Core Based Statistical Area (CBSA). 

For each amenity category $k$, the index is defined as the interaction of review volume and rating quality:

$$ADI_{cbsa, k} = \sum_{i=1}^{N_k} (\text{Reviews}_i \times \text{Rating}_i)$$

Where:
* $N_k$ represents the set of unique natural amenity locations found within the search radius of the CBSA centroid.
* $\text{Reviews}_i$ is the total number of user reviews (proxy for visitation/popularity).
* $\text{Rating}_i$ is the average star rating (proxy for quality).

### Classification of Amenities

Amenities are classified into five distinct categories to map to physical landscape constraints (slope, water, wetlands) while minimizing multicollinearity.

| Category | Description | Keywords |
| :--- | :--- | :--- |
| **1. Hiking** ($ADI_{hike}$) | Captures demand for terrestrial recreation. | `hiking trail`, `trailhead`, `hiking area` |
| **2. Natural Amenity Recreation** ($ADI_{rec}$) | Captures demand for **active** outdoor engagement utilizing the physical landscape. Covers slope-dependent activities, high-energy water sports, and vertical terrain. *Filters exclude indoor gyms/pools.* | `ski resort`, `ski area`, `jet ski`, `mountain biking`, `rock climbing`, `zip line`, `rafting`, `kayaking`, `scuba diving`, `surf school`, `winter sports area` |
| **3. Water Amenities** ($ADI_{water}$) | Captures demand for water access and passive features. Includes waterfalls as they are primarily visual attractions. | `public beach`, `seashore`, `coastline access`, `marina`, `public boat ramp`, `swimming lake`, `fishing pier`, `waterfall` |
| **4. Viewpoints** ($ADI_{view}$) | Captures passive visual demand. Controls for the visual utility of the landscape, distinguishing "views" from physical "slope" utility. | `scenic overlook`, `vista point` |
| **5. Nature Preserves** ($ADI_{nature}$) | Captures demand for protected open spaces and wetlands. | `nature preserve`, `wildlife refuge`, `wetlands park`, `bird sanctuary` |

### Econometric Justification

By explicitly controlling for, e.g., **Active Recreation** ($ADI_{rec}$), we account for the high housing demand in cities that offer outdoor lifestyle amenities (e.g., ski towns or surf destinations). This ensures that models control the premium paid for recreational access.

## Data Transformation

The raw ADI values exhibit extreme right-skewness (e.g., Miami, FL vs. Aberdeen, SD). To address heteroskedasticity and leverage outliers, apply a natural log transformation before inclusion in a regression model. 

## Requirements

The code requires the following R packages:
* `googleway` (for Google Places API)
* `data.table` (for efficient data handling)
* `sf` (for spatial operations)

*Note: You must obtain a valid Google Places API Key to run the data collection scripts.*

## How to Cite

If you use this code or methodology in your research, please cite it as follows:

**APA:**
Lutz, C. (2025). *Natural Amenity Demand Index Construction using Google Places*. GitHub. https://github.com/ChandlerLutz/gmaps-natural-amenities-2025

**BibTeX:**
```bibtex
@misc{lutz2025amenities,
  author = {Lutz, Chandler},
  title = {Natural Amenity Demand Index Construction using Google Places},
  year = {2025},
  publisher = {GitHub},
  journal = {GitHub repository},
  howpublished = {\url{[https://github.com/ChandlerLutz/gmaps-natural-amenities-2025](https://github.com/ChandlerLutz/gmaps-natural-amenities-2025)}}
}
