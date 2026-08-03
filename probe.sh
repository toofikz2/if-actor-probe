#!/usr/bin/env bash
set +e
API=https://api.github.com
I167='I_kwDORspX2c8AAAABLRgHCQ'
I168='I_kwDORspX2c8AAAABLR0DQA'
F_EFFORT='IFSS_kgDOAmmK6Q'
O_EFF_LOW='IFSSO_kgDOBDibMg'
O_EFF_HIGH='IFSSO_kgDOBDibMA'

gql() { local label="$1"; shift; local q="$1"
  printf '%s\n' "===== GQL $label ====="
  python3 - "$q" <<'PY'
import json,sys
json.dump({"query":sys.argv[1]}, open("/tmp/q.json","w"))
PY
  printf -- '-- request:\n'; cat /tmp/q.json; printf '\n\n-- response (headers retained, round 5):\n'
  curl -s -D - -w '\nHTTP_STATUS:%{http_code}\n' -H "Authorization: bearer $GH_TOKEN" -H 'Content-Type: application/json' -X POST "$API/graphql" --data-binary @/tmp/q.json
  printf '%s\n' "===== END GQL $label ====="; }

rest() { local label="$1"; local method="$2"; local url="$3"; shift 3
  printf '%s\n' "===== REST $label ====="
  printf -- '-- %s %s\n-- response:\n' "$method" "$url"
  curl -s -D - -w '\nHTTP_STATUS:%{http_code}\n' -X "$method" -H "Authorization: Bearer $GH_TOKEN" -H 'Accept: application/vnd.github+json' "$@" "$API$url"
  printf '%s\n' "===== END REST $label ====="; }

echo "############ I0  identity of the principal ############"
gql I0 '{viewer{login databaseId}}'
rest I0R GET /installation/repositories

echo "############ CANARY  the member wrote Start date=2091-04-17 / Target date=2058-09-23 at 17:05:21Z, minutes before this run ############"

echo "############ H  the minimal pair, headers retained, one 19-char insertion apart ############"
gql H1 '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){issueFieldValues(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id name field{__typename ... on IssueFieldSingleSelect{name visibility}}} ... on IssueFieldDateValue{id value field{__typename ... on IssueFieldDate{name visibility}}}}}}}}'
gql H2 '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){viewerCanSetFields issueFieldValues(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id name field{__typename ... on IssueFieldSingleSelect{name visibility}}} ... on IssueFieldDateValue{id value field{__typename ... on IssueFieldDate{name visibility}}}}}}}}'

echo "############ R  the SAME token on the REST twin -- read side ############"
rest R1 GET /repos/tooforg/public-test-repo/issues/167/issue-field-values
rest R2 GET /repos/tooforg/public-test-repo/issues/168/issue-field-values
rest R3 GET /orgs/tooforg/issue-fields
rest R4 GET /orgs/tooforg/members
rest R5 GET /orgs/tooforg

echo "############ W  the four value mutations under a server-attested permissions:{} token ############"
gql W0 "{node(id:\"$I168\"){... on Issue{viewerCanSetFields issueFieldValues(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id name field{__typename ... on IssueFieldSingleSelect{name visibility}}}}}}}}"
gql W1 "mutation{createIssueFieldValue(input:{issueId:\"$I168\",issueField:{fieldId:\"$F_EFFORT\",singleSelectOptionId:\"$O_EFF_LOW\"}}){clientMutationId}}"
gql W2 "mutation{updateIssueFieldValue(input:{issueId:\"$I168\",issueField:{fieldId:\"$F_EFFORT\",singleSelectOptionId:\"$O_EFF_HIGH\"}}){clientMutationId}}"
gql W3 "{node(id:\"$I168\"){... on Issue{viewerCanSetFields issueFieldValues(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id name field{__typename ... on IssueFieldSingleSelect{name visibility}}}}}}}}"
rest W4 PUT /repos/tooforg/public-test-repo/issues/168/issue-field-values -H 'Content-Type: application/json' --data-binary '{"issue_fields":[{"issue_field_id":40471273,"single_select_option_id":70818612}]}'

echo "############ Q3U  unprimed twins for the blast-radius connections tested primed only in round 3 ############"
gql Q3U-sub '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){subIssues(first:10){totalCount nodes{number title}}}}}'
gql Q3P-sub '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){viewerCanSetFields subIssues(first:10){totalCount nodes{number title}}}}}'
gql Q3U-tracked '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){trackedInIssues(first:10){totalCount nodes{number title}}}}}'
gql Q3P-tracked '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){viewerCanSetFields trackedInIssues(first:10){totalCount nodes{number title}}}}}'
gql Q3U-uce '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){userContentEdits(first:10){totalCount nodes{editedAt}}}}}'
gql Q3P-uce '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){viewerCanSetFields userContentEdits(first:10){totalCount nodes{editedAt}}}}}'

echo "############ DONE ROUND 5 ############"
