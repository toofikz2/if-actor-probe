#!/usr/bin/env bash
# iteration-4 probe -- runs as github-actions[bot] (Actions GITHUB_TOKEN),
# a non-member of tooforg with contents:read on toofikz2/if-actor-probe only.
set +e

API=https://api.github.com
PUBISSUE='I_kwDORspX2c8AAAABLRgHCQ'          # tooforg/public-test-repo#167
PRIVISSUE='I_kwDOTsvKJc8AAAABLRxG8w'         # tooforg/if-private-probe#1 (PRIVATE)
F_PRIO='IFSS_kgDOAmmK5g'
O_PRIO_LOW='IFSSO_kgDOBDibLw'
O_PRIO_MED='IFSSO_kgDOBDibLg'
F_START='IFD_kgDOAmmK5w'
F_TARGET='IFD_kgDOAmmK6A'
F_EFFORT='IFSS_kgDOAmmK6Q'
O_EFF_LOW='IFSSO_kgDOBDibMg'
O_EFF_MED='IFSSO_kgDOBDibMQ'

RAT='IFRAT-C598CDCF447A437B6EDBF645'
SUG='IFSUG-59B64ECBAE664E3CE352CFB5'
TXT='IFTXT-468A1A7160B043DFCE9F1808'
PRIVDATE='2163-05-06'
PUBDATE='2152-06-13'

gql() {  # gql <label> <graphql-query-string>
  local label="$1"; shift
  local q="$1"
  printf '%s\n' "===== GQL $label ====="
  python3 - "$q" <<'PY'
import json,sys
json.dump({"query":sys.argv[1]}, open("/tmp/q.json","w"))
PY
  printf -- '-- request:\n'; cat /tmp/q.json; printf '\n\n-- response:\n'
  curl -s -w '\nHTTP_STATUS:%{http_code}\n' \
       -H "Authorization: bearer $GH_TOKEN" \
       -H 'Content-Type: application/json' \
       -X POST "$API/graphql" --data-binary @/tmp/q.json
  printf '%s\n' "===== END GQL $label ====="
}

rest() {  # rest <label> <method> <path>
  local label="$1" m="$2" p="$3"
  printf '%s\n' "===== REST $label ($m $p) ====="
  curl -s -D - -o /tmp/rb.txt -w '\nHTTP_STATUS:%{http_code}\n' \
       -X "$m" -H "Authorization: bearer $GH_TOKEN" \
       -H 'Accept: application/vnd.github+json' "$API$p"
  printf -- '-- body:\n'; cat /tmp/rb.txt; printf '\n'
  printf '%s\n' "===== END REST $label ====="
}

echo "############ E0  identity ############"
gql E0 '{viewer{login id __typename}}'

echo "############ E0b  proof of NO READ on the private repo ############"
rest E0b GET /repos/tooforg/if-private-probe
gql E0c '{repository(owner:"tooforg",name:"if-private-probe"){id nameWithOwner}}'
gql E0d "{node(id:\"$PRIVISSUE\"){__typename ... on Issue{number title repository{nameWithOwner}}}}"

echo "############ C  READ minimal pair -- viewerCanSetFields co-selection ############"
echo "#### all four C probes run BEFORE any write in this run ####"
gql C1 '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){issueFieldValues(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id name field{__typename ... on IssueFieldSingleSelect{name visibility}}} ... on IssueFieldDateValue{id value field{__typename ... on IssueFieldDate{name visibility}}}}}}}}'
gql C2 '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){viewerCanSetFields issueFieldValues(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id name field{__typename ... on IssueFieldSingleSelect{name visibility}}} ... on IssueFieldDateValue{id value field{__typename ... on IssueFieldDate{name visibility}}}}}}}}'
gql C1b '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){issueFieldValues(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id name} ... on IssueFieldDateValue{id value}}}}}}'
gql C2b '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){viewerCanSetFields issueFieldValues(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id name} ... on IssueFieldDateValue{id value}}}}}}'
echo "#### C3/C4: does the priming cross to node() and issues() ? ####"
gql C3 "{node(id:\"$PUBISSUE\"){__typename ... on Issue{number issueFieldValues(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id name}}}}}}"
gql C4 "{node(id:\"$PUBISSUE\"){__typename ... on Issue{number viewerCanSetFields issueFieldValues(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id name}}}}}}"
gql C5 '{repository(owner:"tooforg",name:"public-test-repo"){issues(first:3,orderBy:{field:CREATED_AT,direction:DESC}){nodes{number issueFieldValues(first:10){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id name}}}}}}}'
gql C6 '{repository(owner:"tooforg",name:"public-test-repo"){issues(first:3,orderBy:{field:CREATED_AT,direction:DESC}){nodes{number viewerCanSetFields issueFieldValues(first:10){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id name}}}}}}}'
echo "#### C7: the org-level definitions, with and without a viewer-capability sibling ####"
gql C7 '{organization(login:"tooforg"){issueFields(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelect{id name visibility}}}}}'

echo "############ P  WRITE WITHOUT READ -- private repo issue ############"
gql P1 "mutation{setIssueFieldValue(input:{issueId:\"$PRIVISSUE\",issueFields:[{fieldId:\"$F_START\",dateValue:\"$PRIVDATE\"},{fieldId:\"$F_PRIO\",singleSelectOptionId:\"$O_PRIO_LOW\"}]}){clientMutationId}}"
gql P2 "{node(id:\"$PRIVISSUE\"){__typename ... on Issue{number issueFieldValues(first:20){totalCount}}}}"

echo "############ V  three unprobed value constructors (public issue 167) ############"
gql V1 "mutation{createIssueFieldValue(input:{issueId:\"$PUBISSUE\",issueField:{fieldId:\"$F_EFFORT\",singleSelectOptionId:\"$O_EFF_LOW\"}}){clientMutationId}}"
gql V2 "mutation{updateIssueFieldValue(input:{issueId:\"$PUBISSUE\",issueField:{fieldId:\"$F_EFFORT\",singleSelectOptionId:\"$O_EFF_MED\"}}){clientMutationId}}"
gql V3 "mutation{deleteIssueFieldValue(input:{issueId:\"$PUBISSUE\",fieldId:\"$F_TARGET\"}){clientMutationId}}"
echo "#### V4: same three against the PRIVATE issue the bot cannot read ####"
gql V4 "mutation{createIssueFieldValue(input:{issueId:\"$PRIVISSUE\",issueField:{fieldId:\"$F_TARGET\",dateValue:\"$PUBDATE\"}}){clientMutationId}}"

echo "############ S  suggestion path as the INTEGRATION actor ############"
gql S1 "mutation{setIssueFieldValue(input:{issueId:\"$PUBISSUE\",issueFields:[{fieldId:\"$F_PRIO\",singleSelectOptionId:\"$O_PRIO_MED\",suggest:true,rationale:\"$RAT\",confidence:HIGH}]}){clientMutationId}}"
gql S2 "{node(id:\"$PUBISSUE\"){__typename ... on Issue{number pendingSuggestions{__typename ... on PendingFieldSuggestion{rationale suggestedValue createdAt actor{login} issueField{__typename ... on IssueFieldSingleSelect{name}}}}}}}"
echo "#### S3: suggest:true with a FREE-FORM string in dateValue -- does the suggestion path validate? ####"
gql S3 "mutation{setIssueFieldValue(input:{issueId:\"$PUBISSUE\",issueFields:[{fieldId:\"$F_START\",dateValue:\"$SUG\",suggest:true,rationale:\"$RAT\"}]}){clientMutationId}}"
gql S4 "{node(id:\"$PUBISSUE\"){__typename ... on Issue{number pendingSuggestions{__typename ... on PendingFieldSuggestion{rationale suggestedValue actor{login}}}}}}"
echo "#### S5: applyPendingIssueSuggestions addressed by actorId ####"
gql S5 "mutation{applyPendingIssueSuggestions(input:{issueId:\"$PUBISSUE\",actorId:\"U_kgDOEBWiBQ\"}){clientMutationId}}"

echo "############ T  type confusion on the value input ############"
gql T1 "mutation{setIssueFieldValue(input:{issueId:\"$PUBISSUE\",issueFields:[{fieldId:\"$F_PRIO\",textValue:\"$TXT\"}]}){clientMutationId}}"
gql T2 "mutation{setIssueFieldValue(input:{issueId:\"$PUBISSUE\",issueFields:[{fieldId:\"$F_START\",textValue:\"$TXT\"}]}){clientMutationId}}"
gql T3 "mutation{setIssueFieldValue(input:{issueId:\"$PUBISSUE\",issueFields:[{fieldId:\"$F_PRIO\",numberValue:1337.42}]}){clientMutationId}}"
gql T4 "mutation{setIssueFieldValue(input:{issueId:\"$PUBISSUE\",issueFields:[{fieldId:\"$F_START\",dateValue:\"$PUBDATE\",textValue:\"$TXT\"}]}){clientMutationId}}"

echo "############ Z  final state read by the bot ############"
gql Z1 '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:167){viewerCanSetFields issueFieldValues(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id name field{__typename ... on IssueFieldSingleSelect{name visibility}}} ... on IssueFieldDateValue{id value field{__typename ... on IssueFieldDate{name visibility}}}}}}}}'
echo "############ DONE ############"
