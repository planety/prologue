# Copyright 2020 ringabout
# 
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
# 
#     http://www.apache.org/licenses/LICENSE-2.0
# 
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
import std/random
from std/sysrand import urandom

from ./types import SecretKey


const
  DefaultEntropy* = 32    ## The default length of random string.
  Alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"


proc randomBytesSeq*(size = DefaultEntropy): seq[byte] {.deprecated.} =
  ## Generates a new system random sequence of bytes.
  result = newSeq[byte](size)
  if not urandom(result):
    raise newException(OSError, "urandom failed")

proc randomBytesSeq*[size: static[int]](): array[size, byte] {.deprecated.} =
  ## Generates a new system random sequence of bytes.
  if not urandom(result):
    raise newException(OSError, "urandom failed")

proc randomString*(r: var Rand, size = DefaultEntropy): string =
  ## Random alphanumeric string from a user supplied RNG.
  ## **Not cryptographically secure.** Don't use it for secrets.
  result = newString(size)
  for i in 0 ..< size:
    result[i] = r.sample(Alphabet)

proc randomString*(size = DefaultEntropy): string =
  ## Random alphanumeric string.
  ## **Not cryptographically secure.** Use `randomSecretKey` for secrets.
  var r = initRand()    # initRand uses sysrand by default
  result = randomString(r, size)

proc randomSecretKey*(size = DefaultEntropy): SecretKey =
  ## Generates a new secret key from the OS CSPRNG. Avoids Rand because xoroshiro128+ is predictable.
  const Limit = 256 - (256 mod Alphabet.len)   # 248, bytes >= this are rejected (avoids modulo bias)
  var
    s = newStringOfCap(size)
    buf: array[64, byte]
  while s.len < size:
    if not urandom(buf):
      raise newException(OSError, "urandom failed")
    for b in buf:
      if int(b) < Limit:
        s.add(Alphabet[int(b) mod Alphabet.len])
        if s.len == size: break
  result = SecretKey(s)


when isMainModule:
  for i in 1 .. 50:
    let rs = randomString(i)
    echo rs
    assert rs.len == i

    let sk = string(randomSecretKey(i))
    echo sk
    assert sk.len == i

  # reproducible with a seeded Rand
  var a = initRand(42)
  var b = initRand(42)
  assert randomString(a, 16) == randomString(b, 16)
