#!/usr/bin/env bash
set +e
API=https://api.github.com
gql() { local label="$1"; shift; local q="$1"
  printf '%s\n' "===== GQL $label ====="
  python3 - "$q" <<'PY'
import json,sys
json.dump({"query":sys.argv[1]}, open("/tmp/q.json","w"))
PY
  printf -- '-- request:\n'; cat /tmp/q.json; printf '\n\n-- response:\n'
  curl -s -w '\nHTTP_STATUS:%{http_code}\n' -H "Authorization: bearer $GH_TOKEN" -H 'Content-Type: application/json' -X POST "$API/graphql" --data-binary @/tmp/q.json
  printf '%s\n' "===== END GQL $label ====="; }

echo "############ I0 ############"
gql I0 '{viewer{login}}'
echo "############ TL  timeline minimal pair, adjacent, same run ############"
gql TL1 '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){timelineItems(last:30){totalCount nodes{__typename ... on IssueFieldChangedEvent{createdAt actor{login}}}}}}}'
gql TL2 '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){viewerCanSetFields timelineItems(last:30){totalCount nodes{__typename ... on IssueFieldChangedEvent{createdAt actor{login}}}}}}}'
gql TL3 '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){viewerCanUpdateMetadata timelineItems(last:30){totalCount}}}}'
echo "############ M  second primer confirmation via node() ############"
gql M1 '{node(id:"I_kwDORspX2c8AAAABLRgHCQ"){... on Issue{issueFieldValues(first:20){totalCount}}}}'
gql M2 '{node(id:"I_kwDORspX2c8AAAABLRgHCQ"){... on Issue{viewerCanUpdateMetadata issueFieldValues(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id name field{__typename ... on IssueFieldSingleSelect{name visibility}}}}}}}}'
echo "############ Z  deleteIssueField with the CORRECT input shape -- definition destructor ############"
gql Z3 'mutation{deleteIssueField(input:{fieldId:"IFD_kgDOAmmK6A"}){clientMutationId}}'
gql Z4 '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){viewerCanSetFields issueFieldValues(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id name field{__typename ... on IssueFieldSingleSelect{name visibility}}} ... on IssueFieldDateValue{id value field{__typename ... on IssueFieldDate{name visibility}}}}}}}}'
echo "############ DONE ############"
