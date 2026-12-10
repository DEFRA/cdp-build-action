#!/bin/bash

failures=0

check() {
    local name=$1 expected=$2 actual=$3
    if [ "$expected" == "$actual" ]
    then
        echo "ok   ${name}"
    else
        echo "FAIL ${name}: expected '${expected}', got '${actual}'"
        failures=$((failures + 1))
    fi
}

report() {
    if [ "$failures" -gt 0 ]
    then
        echo "${failures} test(s) failed"
        exit 1
    fi
    echo "All tests passed"
}
