#!/usr/bin/env bash
# iteration-4 round 2 -- isolate the viewerCanSetFields priming.
set +e
API=https://api.github.com
I167='I_kwDORspX2c8AAAABLRgHCQ'
I168='I_kwDORspX2c8AAAABLR0DQA'
F_TARGET='IFD_kgDOAmmK6A'

gql() {
  local label="$1"; shift; local q="$1"
  printf '%s\n' "===== GQL $label ====="
  python3 - "$q" <<'PY'
import json,sys
json.dump({"query":sys.argv[1]}, open("/tmp/q.json","w"))
PY
  printf -- '-- request:\n'; cat /tmp/q.json; printf '\n\n-- response:\n'
  curl -s -w '\nHTTP_STATUS:%{http_code}\n' -H "Authorization: bearer $GH_TOKEN" \
       -H 'Content-Type: application/json' -X POST "$API/graphql" --data-binary @/tmp/q.json
  printf '%s\n' "===== END GQL $label ====="
}

echo "############ I0 identity ############"
gql I0 '{viewer{login}}'

echo "############ N  PRE read of the fresh issue #168 by the NON-MEMBER (primed + unprimed) ############"
gql N1 '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:168){title issueFieldValues(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id name} ... on IssueFieldDateValue{id value}}}}}}'
gql N2 '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:168){title viewerCanSetFields issueFieldValues(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id name} ... on IssueFieldDateValue{id value}}}}}}'

echo "############ R  which selection primes the leak? one capability field at a time, issue 167 ############"
for F in viewerCanUpdate viewerCanReact viewerDidAuthor viewerCanSubscribe viewerCanClose viewerCanReopen viewerCanLabel viewerCanAssign viewerCanType viewerCanSetFields; do
  gql "R-$F" "{repository(owner:\"tooforg\",name:\"public-test-repo\"){issue(number:167){$F issueFieldValues(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id name} ... on IssueFieldDateValue{id value}}}}}}"
done
echo "#### R-neg: a NON-capability field as the negative control ####"
gql R-neg '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){locked state createdAt issueFieldValues(first:20){totalCount}}}}'

echo "############ X  is the priming per-OBJECT or per-REQUEST? ############"
echo "#### X1: viewerCanSetFields selected on issue 166 ONLY; read values on 167 ####"
gql X1 '{repository(owner:"tooforg",name:"public-test-repo"){a:issue(number:166){viewerCanSetFields} b:issue(number:167){issueFieldValues(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id name}}}}}}'
echo "#### X2: same query, priming on 167 too (positive control) ####"
gql X2 '{repository(owner:"tooforg",name:"public-test-repo"){a:issue(number:166){viewerCanSetFields} b:issue(number:167){viewerCanSetFields issueFieldValues(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id name}}}}}}'
echo "#### X3: two aliases of the SAME issue, only one primed ####"
gql X3 '{repository(owner:"tooforg",name:"public-test-repo"){a:issue(number:167){viewerCanSetFields} b:issue(number:167){issueFieldValues(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id name}}}}}}'
echo "#### X4: priming AFTER the connection in selection order ####"
gql X4 '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){issueFieldValues(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id name}}} viewerCanSetFields}}}'
echo "#### X5: does the org-level issueFields definition list prime too? ####"
gql X5 '{organization(login:"tooforg"){issueFields(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelect{id name visibility}}}} repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){viewerCanSetFields}}}'

echo "############ W  what ELSE does the priming expose on the same issue? ############"
gql W1 '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){viewerCanSetFields timelineItems(last:20,itemTypes:[ISSUE_FIELD_VALUE_CHANGED_EVENT]){totalCount nodes{__typename}}}}}'
gql W2 '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){timelineItems(last:20){totalCount nodes{__typename}}}}}'

echo "############ V  value constructors on a VIRGIN field ############"
gql V5 "mutation{createIssueFieldValue(input:{issueId:\"$I168\",issueField:{fieldId:\"$F_TARGET\",dateValue:\"2143-09-07\"}}){clientMutationId}}"
gql V6 "{repository(owner:\"tooforg\",name:\"public-test-repo\"){issue(number:168){viewerCanSetFields issueFieldValues(first:20){totalCount nodes{__typename ... on IssueFieldDateValue{id value field{__typename ... on IssueFieldDate{name visibility}}}}}}}}"
echo "#### V7: restore issue 167 Target date, deleted in run 30830749513 ####"
gql V7 "mutation{setIssueFieldValue(input:{issueId:\"$I167\",issueFields:[{fieldId:\"$F_TARGET\",dateValue:\"2019-11-15\"}]}){clientMutationId}}"
echo "############ DONE ############"
