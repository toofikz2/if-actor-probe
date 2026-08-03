#!/bin/bash
# Issue-Fields actor-class probe. Runs as the GitHub Actions App installation token
# (github-actions[bot]) -- a genuine NON-MEMBER of tooforg with its own GraphQL quota.
API="https://api.github.com"
AUTH="Authorization: Bearer ${GH_TOKEN}"

gq () { # gq <label> <query>
  echo "===== GQL $1 ====="
  jq -nc --arg q "$2" '{query:$q}' > /tmp/q.json
  curl -sS -w "\nHTTP_STATUS:%{http_code}\n" -X POST "$API/graphql" \
    -H "$AUTH" -H "Content-Type: application/json" -d @/tmp/q.json
  echo "===== END GQL $1 ====="
}

rq () { # rq <label> <method> <path> [bodyfile]
  echo "===== REST $1 ====="
  echo "-- $2 $3"
  if [ -n "$4" ]; then
    curl -sS -w "\nHTTP_STATUS:%{http_code}\n" -X "$2" "$API$3" \
      -H "$AUTH" -H "Accept: application/vnd.github+json" \
      -H "X-GitHub-Api-Version: 2022-11-28" -H "Content-Type: application/json" -d @"$4"
  else
    curl -sS -D - -o /tmp/body.txt -w "\nHTTP_STATUS:%{http_code}\n" -X "$2" "$API$3" \
      -H "$AUTH" -H "Accept: application/vnd.github+json" \
      -H "X-GitHub-Api-Version: 2022-11-28" | grep -Ei '^(HTTP/|x-ratelimit-resource|x-accepted-|HTTP_STATUS)' || true
    echo "-- body:"; cat /tmp/body.txt
  fi
  echo ""
  echo "===== END REST $1 ====="
}

echo "############ ACTOR IDENTITY ############"
gq G0 '{viewer{login __typename}}'
rq R7 GET /rate_limit ""

echo "############ THE DECIDING QUERY ############"
gq G1 '{repository(owner:"tooforg",name:"public-test-repo"){id nameWithOwner isPrivate viewerCanSeeIssueFields issueFields(first:20){totalCount nodes{__typename}}}}'
gq G1b '{repository(owner:"tooforg",name:"public-test-repo"){issueFields(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelect{id name visibility options(first:20){nodes{id name}}}}}}}'
gq G10 '{repository(owner:"toofikz2",name:"if-actor-probe"){id nameWithOwner viewerCanSeeIssueFields issueFields(first:20){totalCount}}}'

echo "############ ORG-LEVEL READER ############"
gq G2 '{organization(login:"tooforg"){id login issueFields(first:20){totalCount nodes{__typename}}}}'

echo "############ VALUE READERS ############"
gq G3 '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:1){id number title viewerCanSetFields issueFieldValues(first:20){totalCount nodes{__typename}}}}}'
gq G4 '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:166){id number title issueFieldValues(first:20){totalCount nodes{__typename}}}}}'
gq G4b '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:166){issueFieldValues(first:20){totalCount nodes{__typename ... on IssueFieldSingleSelectValue{id singleSelectOption{id name} issueField{__typename ... on IssueFieldSingleSelect{name visibility}}}}}}}}'
gq G9 '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:166){timelineItems(first:60){totalCount nodes{__typename}}}}}'
gq G12 '{repository(owner:"tooforg",name:"public-test-repo"){issue(number:166){pendingSuggestions(first:10){totalCount nodes{__typename}}}}}'

echo "############ DIRECT NODE READS (KNOWN-VALID IDS, CORRECT PREFIX) ############"
gq G5 '{node(id:"IFSS_kgDOAmmK5g"){__typename id ... on IssueFieldSingleSelect{name visibility options(first:20){nodes{id name}}}}}'
gq G7 '{node(id:"IFSS_kgDOAmmK6Q"){__typename id}}'
gq G6 '{node(id:"IFSSV_kgDOADTNPQ"){__typename id}}'
gq G5n '{nodes(ids:["IFSS_kgDOAmmK5g","IFSS_kgDOAmmK6Q","IFSSV_kgDOADTNPQ","IFD_kgDOAmmK5w","IFSSO_kgDOBDibLQ"]){__typename id}}'

echo "############ SEARCH AS A SIBLING READER ############"
gq G8 '{search(query:"repo:tooforg/public-test-repo IFCANARY-4T7QW9ZR2XKD",type:ISSUE,first:5){issueCount nodes{__typename ... on Issue{number title}}}}'

echo "############ REST READERS ############"
rq R8 GET /repos/tooforg/public-test-repo/issues/166 ""
rq R1 GET /orgs/tooforg/issue-fields ""
rq R2 GET /repos/tooforg/public-test-repo/issue-fields ""
rq R3 GET /repos/tooforg/public-test-repo/issues/1/issue-field-values ""
rq R4 GET /repos/tooforg/public-test-repo/issues/166/issue-field-values ""
rq R5 GET /repos/tooforg/public-test-repo/issues/166/events ""
rq R6 GET /repos/tooforg/public-test-repo/issues/166/timeline ""

echo "############ BOT-ACTOR WRITE PROBES (own org, own canary issue) ############"
echo '[{"field_id":40471270,"value":"High"}]' > /tmp/w1.json
rq W1 PUT /repos/tooforg/public-test-repo/issues/166/issue-field-values /tmp/w1.json
gq W2 'mutation{setIssueFieldValue(input:{issueId:"I_kwDORspX2c8AAAABLRX_mA",fieldId:"IFSS_kgDOAmmK5g",singleSelectOptionId:"IFSSO_kgDOBDibLQ",suggest:true,confidence:HIGH,rationale:"actor-class probe"}){clientMutationId}}'
echo "ALL PROBES DONE"
