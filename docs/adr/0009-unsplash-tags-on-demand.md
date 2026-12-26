# 0009: Load Unsplash tags on demand

Status: Accepted by Scott, 26 December 2026.

## Context

The random-photo batches used by both slideshows omit tags. Unsplash's individual-photo endpoint returns an ordered tags list. Fetching it automatically for each slide would exhaust the shared demo allowance of 50 requests an hour.

## Decision

Show a Show tags button for Unsplash photos. Only an explicit click may fetch that photo's tags. Display the first three nonempty titles in API order as links to Unsplash's matching photo searches, with the existing referral tags. Do not infer tags from titles or descriptions. NASA has no tag control.

Cache successful answers, including an empty list; leave errors retryable and discard stale UI updates after changing photos. Keep at most 100 tag answers on the Mac/in each browser. The Mac coalesces simultaneous requests and protects the final 10 hourly requests. The website uses the existing Worker, retaining shared answers for 30 days and enforcing its existing 30-request reserve and three-requests-per-minute visitor limit. No key reaches the page. Favorites exports/imports retain known tags.

## Consequences

One uncached click costs one API request. Cached answers need no further request while retained. A busy allowance or network failure leaves a retry action; an empty answer says No tags provided. This is an explicit exception to the rule against per-photo API calls; it does not authorize background tag fetching.
