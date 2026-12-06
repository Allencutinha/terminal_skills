cp ../../03-editing/examples/practice.cpp /tmp/p.cpp
vim -es -c '%s/\<tmp_mean\>/mean/g' -c 'wq' /tmp/p.cpp && grep -n mean /tmp/p.cpp
