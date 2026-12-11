"""Run Shopify & WooCommerce Store Monitor and print the changes it returns.

pip install apify-client
APIFY_TOKEN=... python python_example.py
"""
import os

from apify_client import ApifyClient

client = ApifyClient(os.environ["APIFY_TOKEN"])

run_input = {
    "stores": [
        "https://www.allbirds.com",
        "woocommerce.com",  # a bare domain works too; the platform is detected automatically
    ],
    # "changes": the first run returns every product read as "new", later runs only changes.
    # Direct API runs share one memory per store.
    "mode": "changes",
    "changeTypes": [],  # empty = all: new, price_drop, price_increase, out_of_stock, back_in_stock, removed
    "maxProductsPerStore": 10,  # 0 = whole catalogue (needed for "removed" and older products)
    "outputLevel": "product",
}

# Starts the run and waits for it to finish.
run = client.actor("duongtuanvu1111/shopify-store-monitor").call(run_input=run_input)

for row in client.dataset(run["defaultDatasetId"]).iterate_items():
    if row["status"] != "ok":
        print(f"ERROR {row['store']}: {row['error']}")
        continue
    old = row["previousPrice"] if row["previousPrice"] is not None else "-"
    print(f"{row['store']} {row['changeType']}: {row['title']} {old} -> {row['price']} {row['currency'] or ''}")
    print(f"    {row['url']}")
