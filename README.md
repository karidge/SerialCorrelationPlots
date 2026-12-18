
# Deliverables
## (a) 
Given the M/M/1 SSQ constraints of a job arrival rate of 2 and a traffic intensity of 0.8, I would skip about 65 data points between job delays to be reasonably sure my data is serially uncorrelated.


## (b) 
See sample_delay_autocor.png
This was created with the following command:
```./SIM <(/SIMGRADING/Random 123) <(/SIMGRADING/Random 456) 40 4000 100 2 0.4```


## (c) 
Randomly select *q* unbiased delays out of the first 4*q* candidate delays:

### i.
Based on the fact that the delays are unbiased, I would use an algorithm for non-sequential random sampling without replacement. As a result I would use the algorithm provided in Example 6.5.3 in the textbook. Given my SSQ simulation creates a list of at least 4*q* unbiased delays, this array would be the population (list *a*) and I would create an empty array of length *q*, with *n* = *q* and *m* = length of population array.

### ii. 
The algorithm I would use has one Equilikely() call per sample element. Since an Equilikely() call requires one random number, my simulation would require *q* total Random() calls.



# Using git
git should be installed, or your terminal will prompt u to.
Run ```git clone https://github.com/karidge/SerialCorrelationPlots.git```
The folder will be created.

To push changes to the repository:
```git add .``` // Adds all files to the addition
```git commit -m "Message here"``` // Commit with message
```git push``` // Pushes to the repository

# Running script on docker instance
```dos2unix SIM```
```chmod +x SIM```
```./SIM <(/SIMGRADING/Random 123) <(/SIMGRADING/Random 456) 20 4000 5 1 0.4```