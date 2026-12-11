.PHONY: main crime crime-temporal crime-spatial test-crime cfs cfs-priority cfs-campus test-cfs
 
all: main
 
main: crime cfs dataset3
	jupyter nbconvert \
		--to notebook --execute --inplace \
		main.ipynb
 
# Crime Data Analysis
crime: crime-temporal crime-spatial
 
crime-temporal:
	cd notebooks && jupyter nbconvert \
		--to notebook --execute --inplace \
		crime_analysis_temporal.ipynb
 
crime-spatial:
	cd notebooks && jupyter nbconvert \
		--to notebook --execute --inplace \
		crime_analysis_spatial.ipynb
 
test-crime:
	python -m pytest tests/test_crime_functions.py -v
 
# Calls for Service Analysis
cfs: cfs-priority cfs-campus
 
cfs-priority:
	cd notebooks && jupyter nbconvert \
		--to notebook --execute --inplace \
		cfs_analysis_priority.ipynb
 
cfs-campus:
	cd notebooks && jupyter nbconvert \
		--to notebook --execute --inplace \
		cfs_analysis_campus.ipynb
 
test-cfs:
	Rscript -e 'testthat::test_file("tests/test_cfs_functions.R")'