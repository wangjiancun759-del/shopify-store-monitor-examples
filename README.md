# shopify-store-monitor-examples

Examples for calling the [Shopify & WooCommerce Store Monitor](https://apify.com/duongtuanvu1111/shopify-store-monitor) Apify actor from your own code and automation tools.

The actor takes a list of Shopify or WooCommerce stores and returns one row per change:

- it reads the stores' public product feeds (Shopify `products.json` and the WooCommerce Store API): no browser, no login, no API key,
- the platform is detected automatically from the store URL or domain,
- change types: `new`, `price_drop`, `price_increase`, `out_of_stock`, `back_in_stock`, `removed`, each with `price`, `previousPrice`, `compareAtPrice`, `available` and a product link,
- every row has the same fields: `store`, `platform`, `changeType`, `productId`, `variantId`, `title`, `vendor`, `productType`, `sku`, `price`, `maxPrice`, `previousPrice`, `compareAtPrice`, `currency`, `available`, `url`, `imageUrl`, `publishedAt`, `status`, `error`, `checkedAt`,
- product level (lowest and highest variant price) or variant level (one row per size or color, with SKU),
- with `mode: "changes"` (the default) a daily schedule returns only what changed since the previous run. `mode: "full"` returns the whole catalogue as `snapshot` rows.

This repo contains only examples. The actor itself runs on Apify.

## Quick start

1. Create a free Apify account and copy your API token from **Console > Settings > API & Integrations**.
2. Export it. Never commit it.

   ```bash
   export APIFY_TOKEN=your_token_here
   ```

3. Run one of the examples:

   ```bash
   ./examples/curl.sh                                   # curl (+ jq if installed)

   pip install apify-client
   python examples/python_example.py                    # Python

   npm install apify-client
   node examples/javascript_example.mjs                 # Node.js 18+
   ```

Example input:

```json
{
  "stores": ["https://www.allbirds.com", "https://woocommerce.com", "brooklinen.com"],
  "mode": "changes",
  "changeTypes": ["new", "price_drop", "back_in_stock"],
  "maxProductsPerStore": 0,
  "outputLevel": "product",
  "keywords": []
}
```

Only `stores` is required (default: `https://www.allbirds.com` and `https://woocommerce.com`). `maxProductsPerStore` defaults to 20 (the newest products only); `0` reads the whole catalogue. `changeTypes` empty means all six types.

## What is in here

| Path | What it does |
|---|---|
| [`examples/curl.sh`](examples/curl.sh) | Runs the actor synchronously and prints one line per change |
| [`examples/python_example.py`](examples/python_example.py) | Same with the `apify-client` Python package |
| [`examples/javascript_example.mjs`](examples/javascript_example.mjs) | Same with the `apify-client` npm package |
| [`n8n/workflow.json`](n8n/workflow.json) | n8n workflow: daily schedule, run the actor for new products, price drops and restocks, drop error rows, post each change to Slack |
| [`INTEGRATION.md`](INTEGRATION.md) | Step-by-step setup for n8n, Make, Zapier/webhooks, Google Sheets and plain cron |

## Good to know

- Memory is kept in a key-value store named `shopify-store-monitor-state` in your account, per saved Apify task and store. Runs started directly through the API without a task (including these examples) share one memory per store.
- The first run returns every product it reads as `new` (the baseline). Later runs return only changes.
- With a product limit (`maxProductsPerStore` > 0), price and stock changes are seen only for products inside that window, and `removed` is never reported. Use `0` for price tracking.
- The actor never compares `updated_at`; it compares price and stock of each variant.
- A store that cannot be read becomes one row with `status: "error"` and a reason (for example `blocked (HTTP 429)`); the other stores carry on. If a big store blocks its main domain, try its `xxx.myshopify.com` domain.
- Shopify serves up to 25,000 products per store. Stores above about 7,500 products hit Shopify's rate limit, so a very large store can take 5 to 10 minutes. The sync API endpoint waits at most 300 seconds.
- Price: $1.00 per 1,000 result rows (less on Bronze, Silver and Gold), plus $0.001 per store read successfully in a run and a tiny start fee per run. Stores that fail are charged only for their error row.

## Links

- Actor page: https://apify.com/duongtuanvu1111/shopify-store-monitor
- Actor ID for the API: `duongtuanvu1111~shopify-store-monitor`
- Apify API docs: https://docs.apify.com/api/v2
- apify-client for Python: https://docs.apify.com/api/client/python
- apify-client for JavaScript: https://docs.apify.com/api/client/js
