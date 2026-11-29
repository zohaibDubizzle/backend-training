# Day 1 - curl practice

Lesson: how a backend answers a request.

I used curl -i on the GitHub API so I could see the status and headers for each request.

## GET a repo

```bash
curl -i https://api.github.com/repos/rails/rails
```

Got 200 OK.

Sent: Host: api.github.com, User-Agent: curl/8.7.1, Accept: */*

Got back:
- content-type: application/json, so the body is JSON
- cache-control: public, max-age=60, so it can be cached for a minute
- etag, which I can send back later and get a 304 if nothing changed
- x-ratelimit-limit: 60 and x-ratelimit-remaining: 59, so 60 calls an hour without a token
- x-github-request-id, an id for tracing this request

## POST with a JSON body

```bash
curl -i -X POST https://api.github.com/markdown \
  -H "Content-Type: application/json" \
  -H "Accept: application/vnd.github+json" \
  -d '{"text":"Hello **world**"}'
```

Got 200 OK. Not 201, because nothing was created. GitHub just turns the text into HTML and sends it back.

Sent: Host, User-Agent, Accept: application/vnd.github+json (what I want back), Content-Type: application/json (my body is JSON), Content-Length: 27

Got back: content-type: text/html, so the response doesn't have to be JSON just because the request was. Also content-length: 36, an etag, and x-ratelimit-remaining: 58.

## A repo that doesn't exist

```bash
curl -i https://api.github.com/repos/rails/this-repo-does-not-exist
```

Got 404 Not Found. The error still came back as JSON, and x-ratelimit-remaining went down to 57, so failed calls count too.

## Create a repo without logging in

```bash
curl -i -X POST https://api.github.com/user/repos \
  -H "Content-Type: application/json" -d '{"name":"test"}'
```

Got 401 Requires authentication. I didn't send an Authorization header, which is why it failed. 401 means "who are you?", and logging in would fix it.

## What happens on the server when a partner calls our leads endpoint

1. DNS turns api.example.com into an IP address. That IP belongs to the CDN in front of us, not to our servers.
2. The CDN handles HTTPS, decrypts the request and passes it to our app servers. Partner API paths skip the company login so partners can reach them.
3. Puma gets the request and hands it to Rails, which gives it a request id.
4. The router matches POST /leads to LeadsController#create.
5. The token check reads the token header and finds which account it belongs to. If the token is missing or wrong, we return 403 and stop.
6. Some cleanup checks run: fix up the data, skip leads older than 30 days (returns 200 "skipped"), and validate the phone number.
7. We build the lead and save it to the database.
8. We return 201 with the lead if it saved, or 422 with the errors if it didn't. The response goes back out the same way it came in.
