--!strict
-- Token bucket rate limiter (bible Section 18: one on every remote). Pure: pass the clock in.
-- A bucket holds up to `burst` tokens and refills `rate` tokens per second; each request takes one.

export type Bucket = {
	rate: number,
	burst: number,
	tokens: number,
	last: number,
}

local TokenBucket = {}

function TokenBucket.new(rate: number, burst: number, now: number): Bucket
	assert(rate > 0 and burst >= 1, "rate must be > 0 and burst >= 1")
	return { rate = rate, burst = burst, tokens = burst, last = now }
end

function TokenBucket.take(bucket: Bucket, now: number, cost: number?): boolean
	local need = cost or 1
	local elapsed = math.max(0, now - bucket.last)
	bucket.tokens = math.min(bucket.burst, bucket.tokens + elapsed * bucket.rate)
	bucket.last = now
	if bucket.tokens >= need then
		bucket.tokens -= need
		return true
	end
	return false
end

return TokenBucket
