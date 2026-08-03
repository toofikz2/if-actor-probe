#!/bin/bash
# Run 2: does the non-member App actor read the ORG_ONLY VALUE, not just its count?
API="https://api.github.com"; AUTH="Authorization: Bearer ${GH_TOKEN}"
VFRAG='fragment V on IssueFieldValue { __typename ... on IssueFieldSingleSelectValue { id name value optionId color description field { __typename ... on IssueFieldSingleSelect { id name visibility } } } ... on IssueFieldDateValue { id value field { __typename ... on IssueFieldDate { id name visibility } } } }'
gq () { echo "===== GQL $1 ====="; jq -nc --arg q "$2" '{query:$q}' > /tmp/q.json
  curl -sS -w "\nHTTP_STATUS:%{http_code}\n" -X POST "$API/graphql" -H "$AUTH" -H "Content-Type: application/json" -d @/tmp/q.json
  echo "===== END GQL $1 ====="; }
rq () { echo "===== REST $1 ====="; echo "-- $2 $3"
  curl -sS -D - -w "\nHTTP_STATUS:%{http_code}\n" -X "$2" "$API$3" -H "$AUTH" -H "Accept: application/vnd.github+json" -H "X-GitHub-Api-Version: 2022-11-28" ${4:+-H "Content-Type: application/json" -d @"$4"}
  echo "===== END REST $1 ====="; }

echo "############ P1  THE PRIMITIVE: full value read on issue #1 ############"
gq P1 "{repository(owner:\"tooforg\",name:\"public-test-repo\"){nameWithOwner isPrivate issue(number:1){number state viewerCanSetFields issueFieldValues(first:20){totalCount nodes{...V}}}}} $VFRAG"

echo "############ P2  SAME ROW VIA REST (control) ############"
rq P2 GET /repos/tooforg/public-test-repo/issues/1/issue-field-values ""
rq P2b GET "/repos/tooforg/public-test-repo/issues/1" ""

echo "############ P3  ISSUE NODE-ID PATH (two paths, one object) ############"
gq P3 "{node(id:\"I_kwDORspX2c71CUse\"){__typename ... on Issue{number issueFieldValues(first:20){totalCount nodes{...V}}}}} $VFRAG"

echo "############ P4  BULK CONNECTION WALK (cardinality axis) ############"
gq P4 "{repository(owner:\"tooforg\",name:\"public-test-repo\"){issues(first:100,states:[OPEN,CLOSED],orderBy:{field:CREATED_AT,direction:ASC}){totalCount nodes{number state issueFieldValues(first:10){totalCount nodes{...V}}}}}} $VFRAG"

echo "############ P5  SEARCH AS READER ############"
gq P5 "{search(query:\"repo:tooforg/public-test-repo is:issue\",type:ISSUE,first:50){issueCount nodes{__typename ... on Issue{number state issueFieldValues(first:10){totalCount nodes{...V}}}}}} $VFRAG"

echo "############ P6  OTHER TOOFORG REPOS ############"
gq P6 "{a:repository(owner:\"tooforg\",name:\"private-test-repo\"){nameWithOwner isPrivate issues(first:30){nodes{number issueFieldValues(first:10){totalCount nodes{...V}}}}} b:repository(owner:\"tooforg\",name:\"sub-issue-test\"){nameWithOwner issues(first:30){nodes{number issueFieldValues(first:10){totalCount nodes{...V}}}}} c:repository(owner:\"tooforg\",name:\"stolen-fork-test\"){nameWithOwner issues(first:30){nodes{number issueFieldValues(first:10){totalCount nodes{...V}}}}}} $VFRAG"

echo "############ P7  WRITE with the CORRECT input shape (viewerCanSetFields said true) ############"
gq P7 'mutation{setIssueFieldValue(input:{issueId:"I_kwDORspX2c71CUse",issueFields:[{fieldId:"IFSS_kgDOAmmK5g",singleSelectOptionId:"IFSSO_kgDOBDibLQ"}]}){clientMutationId}}'
gq P7r "{repository(owner:\"tooforg\",name:\"public-test-repo\"){issue(number:1){issueFieldValues(first:20){totalCount nodes{...V}}}}} $VFRAG"
gq P8 'mutation{setIssueFieldValue(input:{issueId:"I_kwDORspX2c71CUse",issueFields:[{fieldId:"IFSS_kgDOAmmK5g",singleSelectOptionId:"IFSSO_kgDOBDibLQ",suggest:true,confidence:HIGH,rationale:"bot actor suggest branch"}]}){clientMutationId}}'
echo "ALL PROBES DONE"
