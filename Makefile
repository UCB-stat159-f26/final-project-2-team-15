.PHONY: main crime crime-temporal crime-spatial test-crime cfs cfs-priority cfs-campus test-cfs uof uof-audit uof-race uof-location test-uof
 
all: main
 
main: crime cfs uof
	jupyter nbconvert \
		--to notebook --execute --inplace \
		main.ipynb

env:
	conda env create -f environment.yml
 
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

# Use of Force Analysis
uof: uof-audit uof-race uof-location

uof-audit:
	cd notebooks && jupyter nbconvert \
		--to notebook --execute --inplace \
		use_of_force_audit.ipynb

uof-race:
	cd notebooks && jupyter nbconvert \
		--to notebook --execute --inplace \
		use_of_force_levels_by_race.ipynb

uof-location:
	cd notebooks && jupyter nbconvert \
		--to notebook --execute --inplace \
		use_of_force_by_location.ipynb

test-uof:
	python -m pytest tests/test_use_of_force_functions.py -v


.PHONY: clean test

clean:
	rm -rf outputs/crime/
	rm -rf outputs/cfs/
	rm -rf outputs/use_of_force/、

# Run All Tests
test: test-crime test-cfs test-uof