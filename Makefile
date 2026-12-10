.PHONY: main crime crime-temporal crime-spatial test-crime

all: main

main: crime dataset2 dataset3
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