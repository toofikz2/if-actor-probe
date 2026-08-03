#!/bin/bash
# SIBLING CONTRAST: the same non-member installation token attempts ORDINARY issue
# mutations on tooforg/public-test-repo#167, then setIssueFieldValue on the same row.
API="https://api.github.com"; AUTH="Authorization: Bearer ${GH_TOKEN}"
ISSUE="I_kwDORspX2c8AAAABLRgHCQ"
gq () { echo "===== GQL $1 ====="; echo "-- request:"; cat /tmp/q.json; echo; echo "-- response:";
  curl -sS -w "\nHTTP_STATUS:%{http_code}\n" -X POST "$API/graphql" -H "$AUTH" -H "Content-Type: application/json" -d @/tmp/q.json
  echo "===== END GQL $1 ====="; }
mk () { jq -nc --arg q "$1" '{query:$q}' > /tmp/q.json; }

echo "############ S0 identity ############"
mk '{viewer{login}}'; gq S0

echo "############ S1 ORDINARY issue mutations -- same principal, same row ############"
mk "mutation{addComment(input:{subjectId:\"$ISSUE\",body:\"sibling-contrast probe\"}){clientMutationId}}"; gq S1_addComment
mk "mutation{updateIssue(input:{id:\"$ISSUE\",body:\"sibling-contrast probe\"}){clientMutationId}}"; gq S2_updateIssue
mk "mutation{closeIssue(input:{issueId:\"$ISSUE\"}){clientMutationId}}"; gq S3_closeIssue
mk "mutation{addLabelsToLabelable(input:{labelableId:\"$ISSUE\",labelIds:[\"LA_kwDORspX2c8AAAABxxxxxx\"]}){clientMutationId}}"; gq S4_addLabels
mk "mutation{addReaction(input:{subjectId:\"$ISSUE\",content:ROCKET}){clientMutationId}}"; gq S5_addReaction
echo "-- REST: ordinary issue edit (PATCH) with the same token:"
echo '{"body":"sibling-contrast probe"}' > /tmp/pe.json
curl -sS -w "\nHTTP_STATUS:%{http_code}\n" -X PATCH "$API/repos/tooforg/public-test-repo/issues/167" -H "$AUTH" -H "Accept: application/vnd.github+json" -H "Content-Type: application/json" -d @/tmp/pe.json
echo "-- REST: ordinary comment (POST) with the same token:"
curl -sS -w "\nHTTP_STATUS:%{http_code}\n" -X POST "$API/repos/tooforg/public-test-repo/issues/167/comments" -H "$AUTH" -H "Accept: application/vnd.github+json" -H "Content-Type: application/json" -d @/tmp/pe.json

echo "############ S6 THE OUTLIER: setIssueFieldValue on the SAME row, same principal ############"
mk "mutation{setIssueFieldValue(input:{issueId:\"$ISSUE\",issueFields:[{fieldId:\"IFD_kgDOAmmK5w\",dateValue:\"2088-01-10\"}]}){clientMutationId}}"; gq S6_setIssueFieldValue
echo "ALL PROBES DONE"
