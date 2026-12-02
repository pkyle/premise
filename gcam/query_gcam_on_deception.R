# Page Kyle, 12/1/2026
# the script queries GCAM outputs from version 9.1 that are stored on a PNNL cluster ("deception")
# These are not available outside of the PNNL network
# It uses the rgcam package to execute the queries and save the output. To get the package, use:
# > devtools::install_github('JGCRI/rgcam')

# Load packages used in this script
library(rgcam)
library(dplyr)
library(tidyr)
library(readr)

  databases <- c("database_basexdbGCAM",
                 "database_basexdbGCAM_2p6",
                 "database_basexdbGCAM_SSP1",
                 "database_basexdbGCAM_SSP1_2p6",
                 "database_basexdbGCAM_SSP2",
                 "database_basexdbGCAM_SSP2_2p6",
                 "database_basexdbGCAM_SSP3",
                 "database_basexdbGCAM_SSP4",
                 "database_basexdbGCAM_SSP4_2p6",
                 "database_basexdbGCAM_SSP5",
                 "database_basexdbGCAM_SSP5_2p6")
  
  query_files <- list.files("queries/", pattern = "\\.xml$")
  # These scenarios don't have DAC enabled, so the query will throw an error. Remove that from the set.
  query_files <- query_files[query_files != "gcam_queries_carbon_dioxide_removal.xml"]

  # First, log in with a specific node and port
  # ssh -L 8984:localhost:8984 deception01

  # And then open up a connection from the folder with the databases we'll use
  # ./basex-server-helper.sh /rcfs/projects/GCAM/gcam-ci-run/gcam-v9.1/output

  # Create the core data project file, and then loop through databases and batch query files,
  # to get all of the batch query outputs loaded into lists
  for(qf in query_files){
    # the project name of each query will be the filename minus gcam_queries_, switching .xml to .proj
    project_filename <- sub(".xml", ".proj", sub("gcam_queries_", "", qf))
    project_file <- loadProject(paste0("rgcam/", project_filename))
    print(project_filename)
    query_file <- paste0("queries/", qf)
    for(db in databases){
      conn <- remoteDBConn(db, "test", "test", "localhost")
      scenario_name <- sub("database_basexdb", "", db)
      output_folder <- paste0("queries/queryresults/", scenario_name)
      project_file <- addScenario(conn, project_file, c(), query_file, clobber = FALSE)
      if (!dir.exists(output_folder)) {
        dir.create(output_folder, recursive = TRUE)
      }
      for(query in listQueries(project_file)){
        outdata <- getQuery(project_file, query, scenario_name)
        write_csv(outdata, paste0(output_folder, "/", query, ".csv"))
      }
    }
  }

