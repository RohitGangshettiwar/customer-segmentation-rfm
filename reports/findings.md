# Findings: Customer Segmentation & Retention

Data: UCI Online Retail II, cleaned to 805,549 transaction lines across 5,878
customers, Dec 2009 - Dec 2011 (UK-based online gift retailer).

## 1. Revenue is extremely concentrated in a small segment

| Segment | Customers | % of Customers | Total Revenue | % of Revenue | Avg Revenue/Customer |
|---|---:|---:|---:|---:|---:|
| Champions | 1,300 | 22.1% | £12.13M | 68.4% | £9,329 |
| Loyal Customers | 698 | 11.9% | £1.89M | 10.6% | £2,702 |
| At Risk | 227 | 3.9% | £1.02M | 5.7% | £4,488 |
| Potential Loyalists | 490 | 8.3% | £0.74M | 4.2% | £1,515 |
| Cannot Lose Them | 597 | 10.2% | £0.62M | 3.5% | £1,030 |
| New Customers | 443 | 7.5% | £0.39M | 2.2% | £891 |
| Lost | 248 | 4.2% | £0.34M | 1.9% | £1,369 |
| Hibernating | 1,275 | 21.7% | £0.33M | 1.8% | £257 |
| Needs Attention | 600 | 10.2% | £0.29M | 1.6% | £486 |

**Insight:** the top 22% of customers (Champions) generate over two-thirds of
revenue. **Recommendation:** protect this segment first — a dedicated loyalty
tier or account-manager-style outreach for Champions has a far higher expected
return than an equal-effort blanket campaign.

## 2. At-Risk and Cannot-Lose-Them customers are the highest-leverage win-back target

"At Risk" customers have high historical frequency/monetary scores but low
recency — they used to buy often and spend well, and have gone quiet. At 227
customers averaging £4,488 lifetime spend, this is a small, high-value list
that's cheap to target directly (e.g. a personalized "we miss you" offer)
compared to acquiring 227 new customers from scratch.

**Recommendation:** build a targeted re-engagement email/offer campaign
specifically for the At Risk + Cannot Lose Them segments (824 customers,
£1.63M combined historical revenue) rather than a generic win-back blast.

## 3. Retention drops off a cliff after month 1, then stabilizes

Average retention by months since first purchase, across all acquisition
cohorts:

| Months since first purchase | 0 | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---:|---:|---:|---:|---:|---:|---:|
| Retention | 100% | 21.2% | 21.9% | 21.6% | 20.5% | 18.8% | 17.8% |

**Insight:** ~79% of new customers never return after their first month. But
of those who *do* survive past month 1, retention flattens out around ~20% and
stays roughly stable through month 6 — this isn't a slow leak, it's a sharp
first-purchase drop-off, then a stable core.

**Recommendation:** the highest-ROI intervention is a first-30-days engagement
flow (onboarding email sequence, second-purchase discount, product
recommendations) aimed at converting first-time buyers into a second purchase
— that's the point where the vast majority of churn happens, not months
later.

## Suggested Next Steps (if extending this project)

- Segment retention curves *by* RFM segment (do Champions retain differently
  than New Customers?)
- Add a basic CLV (customer lifetime value) estimate per segment
- A/B test framing for the proposed win-back campaign (holdout group to
  measure incremental lift)
