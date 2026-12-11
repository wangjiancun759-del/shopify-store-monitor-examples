# Integration guide

How to get new products, price drops and restocks from Shopify or WooCommerce stores delivered to Slack, a spreadsheet or your own system, using the [Shopify & WooCommerce Store Monitor](https://apify.com/duongtuanvu1111/shopify-store-monitor) actor.

All options below rely on the same facts:

- Each result row is one change (`store`, `changeType`, `title`, `price`, `previousPrice`, `compareAtPrice`, `currency`, `available`, `url`, ...). A store that fails is one row with `status: "error"` and an `error` text.
- With `"mode": "changes"` (the default), a run returns only what changed since the previous run. When nothing changed the result is an empty array. The first run returns every product it reads as `new`.
- Memory is kept per saved Apify task and store, in a key-value store named `shopify-store-monitor-state` in your account. Runs started straight from the API without a task share one memory per store. Use one saved task per store list, or one direct-call input per store list.
- `"maxProductsPerStore": 0` reads the whole catalogue. You need it for price changes on older products and for `removed` rows. The default (20) watches only the newest products.

Useful API endpoints (send your token as `Authorization: Bearer <APIFY_TOKEN>`):

| What | Endpoint |
|---|---|
| Run and wait for the rows (max 300 s) | `POST https://api.apify.com/v2/acts/duongtuanvu1111~shopify-store-monitor/run-sync-get-dataset-items` |
| Start a run without waiting | `POST https://api.apify.com/v2/acts/duongtuanvu1111~shopify-store-monitor/runs` |
| Rows of the last successful run | `GET https://api.apify.com/v2/acts/duongtuanvu1111~shopify-store-monitor/runs/last/dataset/items?status=SUCCEEDED` |

Get your token in **Apify Console > Settings > API & Integrations**.

## Option 0: schedule inside Apify (recommended base for all options)

1. Open the [actor page](https://apify.com/duongtuanvu1111/shopify-store-monitor) and click **Try for free**.
2. Paste your stores (URL or domain, one per line). Keep **Mode** on "Only changes since the last run". Set **Max products per store** to 0 if you want price tracking on the whole catalogue, and pick the **Change types** you care about.
3. Click **Start** once. This first run is the baseline and returns every product it reads as `new`.
4. Click **Save as a new task**. Give it a name such as `competitor-stores-daily`. The task now has its own memory.
5. Go to **Schedules > Create new**, choose daily (or every few hours), and add the task.

Now Apify checks the stores on every schedule and each run contains only changes. This is also the best choice for very large stores, because a scheduled run has no 300-second limit. The sections below send the changes somewhere you will see them.

## n8n

Import [`n8n/workflow.json`](n8n/workflow.json), or build it yourself:

1. In n8n, create a credential of type **Header Auth**. Set **Name** to `Authorization` and **Value** to `Bearer <your Apify token>`.
2. Add a **Schedule Trigger** node: every day at 8:00.
3. Add an **HTTP Request** node:
   - Method: `POST`
   - URL: `https://api.apify.com/v2/acts/duongtuanvu1111~shopify-store-monitor/run-sync-get-dataset-items`
   - Authentication: Generic Credential Type, then Header Auth, then the credential from step 1
   - Send Body: on, Body Content Type: JSON, Specify Body: Using JSON
   - JSON: `{"stores": ["https://www.allbirds.com", "brooklinen.com"], "mode": "changes", "changeTypes": ["new", "price_drop", "back_in_stock"], "maxProductsPerStore": 0}`
   - Options, Timeout: `310000` (the sync endpoint waits up to 300 seconds)

   n8n turns each row of the returned array into one item. If nothing changed, the array is empty and the workflow stops here.
4. Add an **IF** node with the condition `{{ $json.status }}` **is equal to** `ok`. This drops error rows (for example a blocked store). Send the false branch to a separate channel if you want to hear about them.
5. On the true branch, add a **Slack** node (Send Message) with the text:

   ```
   {{ $json.changeType }}: {{ $json.title }} ({{ $json.store }})
   {{ $json.previousPrice }} -> {{ $json.price }} {{ $json.currency }}
   {{ $json.url }}
   ```

6. After importing the JSON file, open the HTTP Request and Slack nodes and select your own credentials. The file contains placeholders (`REPLACE_WITH_YOUR_CREDENTIAL_ID`) instead of real credentials. Change the stores and Slack channel, then activate the workflow.

This workflow calls the actor directly, so it uses the shared API memory. If your stores are large (thousands of products) or you prefer to keep the schedule in Apify (Option 0), replace the HTTP Request with a GET to the "rows of the last successful run" endpoint and run the n8n workflow some minutes after the Apify schedule. That endpoint returns the last successful run of the actor in your account, whichever task started it, so it fits best when you have one monitor.

## Make

1. Create a scenario and set its schedule to **Every day**.
2. Add **HTTP > Make a request**:
   - URL: `https://api.apify.com/v2/acts/duongtuanvu1111~shopify-store-monitor/run-sync-get-dataset-items`
   - Method: `POST`
   - Headers: `Authorization` = `Bearer <your Apify token>`
   - Body type: Raw, Content type: JSON (application/json)
   - Request content: `{"stores": ["https://www.allbirds.com"], "changeTypes": ["price_drop"], "maxProductsPerStore": 0}`
   - Parse response: Yes
   - Timeout: 300
3. Run the module once so Make learns the response structure.
4. Add **Flow Control > Iterator** and map the response **Data** array into it. Each bundle is now one change.
5. Optional: click the link after the Iterator and add a **filter**, for example `status` **Equal to** `ok`.
6. Add **Slack > Create a Message** and map `changeType`, `title`, `store`, `previousPrice`, `price`, `currency` and `url` into the text.
7. Save and turn the scenario on.

Make also has an official Apify app. With it you can use **Watch Actor Runs** on the task from Option 0, then **Get Dataset Items**, instead of the HTTP module. That way the task's own memory is used and there is no 300-second limit.

## Zapier, or any webhook receiver, via Apify integrations

This keeps the schedule in Apify (Option 0) and pushes to the other tool when a run finishes.

Zapier:

1. Create a Zap. As the trigger, choose the **Apify** app and the **Finished Task Run** event, connect your Apify account, and select the task from Option 0.
2. Add the action **Apify > Fetch Dataset Items** and map the dataset ID from the trigger.
3. If the step returns several rows at once, add **Looping by Zapier** so each change is handled separately. Optionally add **Filter by Zapier**, for example continue only if `changeType` is `price_drop`.
4. Add **Slack > Send Channel Message**, **Gmail > Send Email** or any other action, using `changeType`, `title`, `store`, `previousPrice`, `price` and `url`.

Plain webhook (a Slack workflow webhook, your own backend):

1. Open the task from Option 0 and go to the **Integrations** tab.
2. Add an **HTTP webhook**. Set the event to **Run succeeded** and the URL to your endpoint.
3. Apify sends a JSON payload that includes `resource.defaultDatasetId`. Your endpoint then fetches `https://api.apify.com/v2/datasets/<defaultDatasetId>/items` with your token. Every row is a change since the previous run, so you can insert them into a price history table keyed on `store` + `productId` + `variantId` + `checkedAt`.

The same **Integrations** tab also lists ready-made Slack and email integrations. They send one message when the run finishes, not one per change, so use them as a "new changes are in" notice.

## Google Sheets

Simplest way: use the Apify Google Sheets integration.

1. Open the task from Option 0, go to **Integrations**, and add **Google Sheets** (connect your Google account when asked).
2. Choose the spreadsheet and set it to append the run's rows after each successful run.

With `mode: "changes"` the sheet becomes a growing log of competitor price and stock changes. For a weekly catalogue export instead, make a second task with `mode: "full"` and `maxProductsPerStore: 0`, and schedule it weekly.

Alternative without an integration: in n8n or Make, follow the steps above and replace the Slack node with **Google Sheets > Append row**, mapping the fields you want.

Do not paste a URL that contains `?token=` into a spreadsheet formula such as `IMPORTDATA`. Anyone with access to the sheet could read your token.

## Plain cron + curl

For a server you already have. No other tool needed.

1. Save the script below as `/usr/local/bin/store-changes.sh` and make it executable.

   ```bash
   #!/usr/bin/env bash
   set -euo pipefail
   rows=$(curl -sS --fail-with-body -X POST \
     "https://api.apify.com/v2/acts/duongtuanvu1111~shopify-store-monitor/run-sync-get-dataset-items" \
     -H "Authorization: Bearer ${APIFY_TOKEN}" \
     -H "Content-Type: application/json" \
     -d '{"stores": ["https://www.allbirds.com", "brooklinen.com"], "changeTypes": ["new", "price_drop", "back_in_stock"], "maxProductsPerStore": 0}')
   changes=$(echo "$rows" | jq -r '.[] | select(.status == "ok") | "\(.changeType) \(.store): \(.title) \(.previousPrice // "") -> \(.price) \(.currency // "")\n  \(.url)"')
   if [ -n "$changes" ]; then
     echo "$changes" | mail -s "Competitor store changes" you@example.com
   fi
   ```

2. Put the token in a file only your user can read, for example `~/.apify_token` with `chmod 600`.
3. Add a crontab line with `crontab -e`:

   ```
   0 8 * * * APIFY_TOKEN=$(cat ~/.apify_token) /usr/local/bin/store-changes.sh
   ```

4. Make sure `jq` and a working `mail` command are installed, or replace `mail` with a `curl` POST to a Slack incoming webhook.

The run uses the shared API memory, so keep one store list per script.
