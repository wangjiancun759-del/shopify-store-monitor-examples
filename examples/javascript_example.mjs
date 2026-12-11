// Run Shopify & WooCommerce Store Monitor and print the changes it returns.
//
// npm install apify-client
// APIFY_TOKEN=... node javascript_example.mjs
import { ApifyClient } from 'apify-client';

const client = new ApifyClient({ token: process.env.APIFY_TOKEN });

const input = {
    stores: [
        'https://www.allbirds.com',
        'woocommerce.com', // a bare domain works too; the platform is detected automatically
    ],
    // "changes": the first run returns every product read as "new", later runs only changes.
    // Direct API runs share one memory per store.
    mode: 'changes',
    changeTypes: [], // empty = all: new, price_drop, price_increase, out_of_stock, back_in_stock, removed
    maxProductsPerStore: 10, // 0 = whole catalogue (needed for "removed" and older products)
    outputLevel: 'product',
};

// Starts the run and waits for it to finish.
const run = await client.actor('duongtuanvu1111/shopify-store-monitor').call(input);
const { items } = await client.dataset(run.defaultDatasetId).listItems();

for (const row of items) {
    if (row.status !== 'ok') {
        console.log(`ERROR ${row.store}: ${row.error}`);
        continue;
    }
    console.log(`${row.store} ${row.changeType}: ${row.title} ${row.previousPrice ?? '-'} -> ${row.price} ${row.currency ?? ''}`);
    console.log(`    ${row.url}`);
}
