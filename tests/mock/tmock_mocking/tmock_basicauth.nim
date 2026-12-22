import ../../../src/prologue
import ../../../src/prologue/mocking
import ../../../src/prologue/middlewares/auth

import std/[uri, base64]


proc verify(ctx: Context, username, password: string): bool =
  username == "prologue" and password == "starlight"

proc home(ctx: Context) {.async.} =
  resp "You logged in."

proc prepareApp(): Prologue =
  result = newApp(settings = newSettings(debug = true))
  result.addRoute("/home", home,
                  middlewares = @[basicAuthMiddleware(realm = "home", verify)])
  mockApp(result)

proc prepareRequest(authorization: string): Request =
  result = initMockingRequest(
    httpMethod = HttpGet,
    headers = newHttpHeaders(),
    url = parseUri("/home"),
    cookies = initCookieJar(),
    postParams = newStringTable(),
    queryParams = newStringTable(),
    formParams = initFormPart(),
    pathParams = newStringTable()
  )
  result.addHeader("Authorization", authorization)

proc run(authorization: string): Context =
  var app = prepareApp()
  result = app.runOnce(prepareRequest(authorization))


block valid_credentials:
  let ctx = run("Basic " & encode("prologue:starlight"))
  doAssert ctx.response.code == Http200, $ctx.response.code
  doAssert ctx.response.body == "You logged in."

block wrong_credentials:
  let ctx = run("Basic " & encode("prologue:wrong"))
  doAssert ctx.response.code == Http401, $ctx.response.code

block missing_payload:
  # https://github.com/planety/prologue/issues/294
  let ctx = run("Basic")
  doAssert ctx.response.code == Http401, $ctx.response.code
  doAssert ctx.response.hasHeader("WWW-Authenticate")

block empty_payload:
  let ctx = run("Basic ")
  doAssert ctx.response.code == Http401, $ctx.response.code

block payload_without_colon:
  let ctx = run("Basic " & encode("prologue"))
  doAssert ctx.response.code == Http401, $ctx.response.code
  doAssert ctx.response.hasHeader("WWW-Authenticate")

block password_with_colon:
  let ctx = run("Basic " & encode("prologue:star:light"))
  doAssert ctx.response.code == Http401, $ctx.response.code
