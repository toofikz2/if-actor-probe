#!/usr/bin/env bash
# iteration-4 round 3 -- blast radius of the priming + definition destructor.
set +e
API=https://api.github.com
I167='I_kwDORspX2c8AAAABLRgHCQ'
I168='I_kwDORspX2c8AAAABLR0DQA'
F_TARGET='IFD_kgDOAmmK6A'
F_PRIO='IFSS_kgDOAmmK5g'
O_PRIO_LOW='IFSSO_kgDOBDibLw'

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

echo "############ I0 identity + the token now carries permissions:{} ############"
gql I0 '{viewer{login id}}'
echo "-- REST control: read the public repo with this token --"
curl -s -D - -o /dev/null -w 'HTTP_STATUS:%{http_code}\n' -H "Authorization: bearer $GH_TOKEN" \
     -H 'Accept: application/vnd.github+json' "$API/repos/tooforg/public-test-repo" | grep -Ei '^HTTP/|x-accepted|HTTP_STATUS'
echo "-- REST control: the REST twin of the mutation --"
curl -s -D - -w '\nHTTP_STATUS:%{http_code}\n' -X PUT -H "Authorization: bearer $GH_TOKEN" \
     -H 'Accept: application/vnd.github+json' \
     -d '{"issue_field_values":[{"issue_field_id":40471270,"value":70818605}]}' \
     "$API/repos/tooforg/public-test-repo/issues/167/issue-field-values"

echo "############ R2  remaining capability fields -- uniqueness of viewerCanSetFields ############"
for F in viewerCanDelete viewerCanSetMilestone viewerCanUpdateMetadata viewerCannotUpdateReasons; do
  gql "R2-$F" "{repository(owner:\"tooforg\",name:\"public-test-repo\"){issue(number:167){$F issueFieldValues(first:20){totalCount}}}}"
done

echo "############ Q  does the priming leak OTHER visibility-filtered connections? ############"
echo "#### seeded: private issue title IFXREF-PRIVATE-5Q8ZK3M7WRT2 in tooforg/if-private-probe (private) ####"
echo "#### seeded: issue 167 is an item of the PRIVATE org project CANARY-PROJ-8QK2ZRT4X9 ####"
gql Q1 '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){timelineItems(last:30,itemTypes:[CROSS_REFERENCED_EVENT,CONNECTED_EVENT]){totalCount nodes{__typename ... on CrossReferencedEvent{source{__typename ... on Issue{number title repository{nameWithOwner isPrivate}}}}}} projectItems(first:10){totalCount nodes{id project{title number url}}} projectsV2(first:10){totalCount nodes{title number url}}}}}'
gql Q2 '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){viewerCanSetFields timelineItems(last:30,itemTypes:[CROSS_REFERENCED_EVENT,CONNECTED_EVENT]){totalCount nodes{__typename ... on CrossReferencedEvent{source{__typename ... on Issue{number title repository{nameWithOwner isPrivate}}}}}} projectItems(first:10){totalCount nodes{id project{title number url}}} projectsV2(first:10){totalCount nodes{title number url}}}}}'
gql Q3 '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){viewerCanSetFields subIssues(first:10){totalCount nodes{number title repository{nameWithOwner isPrivate}}} trackedInIssues(first:10){totalCount nodes{number title repository{nameWithOwner isPrivate}}} userContentEdits(first:5){totalCount nodes{diff editor{login}}}}}}'
gql Q4 '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){viewerCanSetFields timelineItems(last:30){totalCount nodes{__typename}}}}}'

echo "############ D  the DEFINITION-layer twin: Repository.viewerCanSeeIssueFields ############"
gql D1 '{repository(owner:"tooforg",name:"public-test-repo"){issueFields(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelect{id name visibility options{id name}} ... on IssueFieldDate{id name visibility}}}}}'
gql D2 '{repository(owner:"tooforg",name:"public-test-repo"){viewerCanSeeIssueFields issueFields(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelect{id name visibility options{id name}} ... on IssueFieldDate{id name visibility}}}}}'
gql D3 '{repository(owner:"tooforg",name:"public-test-repo"){viewerCanSeeIssueFields} organization(login:"tooforg"){issueFields(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelect{id name visibility options{id name}}}}}}'
gql D4 '{repository(owner:"tooforg",name:"public-test-repo"){viewerCanSeeIssueFields issue(number:167){issueFieldValues(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id name}}}}}}'
gql D5 '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){viewerCanSetFields} issueFields(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelect{id name visibility options{id name}}}}}}'

echo "############ B  cardinality -- ONE request, several issues ############"
gql B1 "mutation{a1:setIssueFieldValue(input:{issueId:\"$I167\",issueFields:[{fieldId:\"$F_PRIO\",singleSelectOptionId:\"$O_PRIO_LOW\"}]}){clientMutationId} a2:setIssueFieldValue(input:{issueId:\"$I168\",issueFields:[{fieldId:\"$F_PRIO\",singleSelectOptionId:\"$O_PRIO_LOW\"}]}){clientMutationId} a3:deleteIssueFieldValue(input:{issueId:\"$I168\",fieldId:\"$F_TARGET\"}){clientMutationId}}"
gql B2 '{repository(owner:"tooforg",name:"public-test-repo"){a:issue(number:167){viewerCanSetFields issueFieldValues(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id name} ... on IssueFieldDateValue{id value}}}} b:issue(number:168){issueFieldValues(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id name} ... on IssueFieldDateValue{id value}}}}}}'

echo "############ Z  the definition destructor -- never fired by any principal ############"
gql Z1 '{__type(name:"DeleteIssueFieldInput"){inputFields{name}}}'
gql Z2 "mutation{deleteIssueField(input:{id:\"$F_TARGET\"}){clientMutationId}}"
echo "############ DONE ############"
