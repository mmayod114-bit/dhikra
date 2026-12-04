#!/bin/bash
# usage: tools/jobs.sh run <id> | status | log <runid>   (REST only; GraphQL is blocked here)
R=mmayod114-bit/dhikra
case "$1" in
 run) gh api repos/$R/actions/workflows/web_job.yml/dispatches -f ref=main -f "inputs[id]=$2" && echo dispatched;;
 status) gh api "repos/$R/actions/runs?per_page=${2:-5}" --jq '.workflow_runs[]|[.id,.name,.status,.conclusion,.run_started_at]|@tsv';;
 log) gh run view "$2" -R $R --log 2>&1 | grep -E "MON|Error|error|Traceback|cards|aligned" | tail -${3:-15} | cut -c1-220;;
 *) echo "run <id> | status [n] | log <runid> [n]";;
esac
