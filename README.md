# FlightOn — Blockchain Flight Delay Protection

**FINTECH 564 educational MVP** — This project is a demonstration, not real insurance. Demo mode uses browser-local simulated balances. Sepolia mode can transact with a deployed test token and Solidity insurance contract. No real USDC or actual airline data are provided.

## What is included

- Responsive Next.js landing page, flight selection, premium/coverage quote, browser-local policy dashboard
- Oracle delay simulator: 0–360 minutes, eligible at **180 minutes or later**
- Solidity contracts: `MockUSDC` and `FlightOnInsurance`
- Full-collateralization check: each outstanding policy reserves 100 test USDC
- Only a designated oracle may settle; each policy settles once; `ReentrancyGuard` protects token transfers
- Hardhat automated tests for eligible claims, ineligible claims, oracle access, reserve shortage, and duplicate settlements
- Sepolia wallet connection, token approval, insurance purchase and oracle settlement action

## Fastest run (browser simulation, no crypto needed)

Requires Node.js 20+.

```bash
npm install
npm run dev
```

Open **http://localhost:3000**, choose **Interactive Demo**, click **Connect Wallet**, create a policy for a future flight, change the delay slider to at least 180 minutes, then click **Settle**.

Demo changes are stored in your browser's localStorage. Reset Demo erases them. The website's 'pool balance' is a simulation, not an actual wallet or contract balance.

## Contracts and tests

```bash
npm run compile
npm test
```

## Optional Sepolia deployment

1. Create a MetaMask test wallet; obtain Sepolia ETH from an appropriate test faucet. **Never use a wallet containing valuable assets or share a private key.**
2. Copy `.env.example` to `.env`. Set `SEPOLIA_RPC_URL` and `PRIVATE_KEY` for a **dedicated test account only**. Do not commit `.env`.
3. Run `npm run deploy:sepolia` and copy the output contract addresses.
4. Create `.env.local` and set `NEXT_PUBLIC_TOKEN_ADDRESS` and `NEXT_PUBLIC_INSURANCE_ADDRESS`.
5. Run `npm run dev`, switch to **Sepolia Testnet**, and connect MetaMask on chain ID `11155111`.
6. The deploy script mints test USDC to the deploying account and adds 5,000 tUSDC as initial capital. For another wallet to buy a policy, transfer some test USDC to it from the deployer (or add a faucet later). Each policy requires **12 tUSDC** and reserves **100 tUSDC**.
7. For a chain settlement, connect the same wallet that deployed the contract (initial `oracle`) and ensure the insured departure timestamp has passed. In production, the oracle must independently verify arrival times before settlement.

### Current Sepolia limitations

- The oracle is a **trusted account**, not a live aviation data provider.
- Browser slider values are demonstration inputs; they are not validated arrival data.
- Frontend purchases use **12:00 UTC** as a simplified departure timestamp for the selected date, not a real timetable.
- On-chain purchases are locally tracked by browser, not indexed globally. Switching browsers or clearing storage removes local display data but does not change on-chain policies.
- Insurance capital deposits are owner-seeded or made by `addCapital`; no LP shares, withdrawals, or automatic yield distributions are implemented.
- A real airline integration should use a flight identifier including operating carrier, date, scheduled departure/arrival UTC, and independent data attestation to prevent ambiguous matching.
- Pilot assumes a static **12 tUSDC premium** and **100 tUSDC payout**; this is not a real underwriting quote.
- This prototype must not be used to collect real premiums or offer insurance coverage.

## Vercel deployment

Push the `FlightOn` directory to a new GitHub repository. In Vercel, **Add New → Project → Import Git Repository**. Next.js is auto-detected. For chain mode, add the two `NEXT_PUBLIC_*` contract address variables in the Vercel project settings and redeploy. **Do not upload `PRIVATE_KEY` to Vercel** (frontend does not need it). A deployed Vercel frontend does **not** deploy the Solidity contract.

## Core design and economic example

- Travelers pay 12 test USDC; a policy triggers at arrival delay >= 180 minutes and pays 100 test USDC.
- Hypothetical pricing: expected claims = 8% × 100 = 8; operating = 1; risk loading = 2; target profit = 1; total premium = 12 tUSDC.
- The 8% rate is an illustrative **assumption**, not a verified frequency for 3-hour delays.
- The pool maintains `lockedReserves = activePolicies × 100 tUSDC` and checks unencumbered token balance before selling another policy.
- Weather-related mass delays cause correlated payout exposure. Full collateralization is deliberately conservative.

## Contract functions

`addCapital(amount)`, `purchasePolicy(flightIdHash, departureTime)`, `settle(policyId, delayMinutes)` (oracle only), `setOracle(address)` (owner only), `availableReserves()`, `lockedReserves()`.

## Security and production gaps

The prototype has not received a professional security audit. A production system would need flight-arrival proof and normalization, oracle dispute mechanisms and redundancy, insurer licensing/partnerships, jurisdiction-specific consumer protections, more accurate actuarial models, a claim cutoff and stale-data handling, reserve and capital governance, emergency response processes, customer support, and independent smart contract audits.

## Recommended course demo

1. Start in Demo mode to show passenger interaction and success/failure conditions.
2. Show Solidity policy issuance and settlement functions.
3. Run `npm test` to explain security constraints.
4. If using Sepolia, show the live transaction in a block explorer and explain oracle trust.
5. Explain the 12/100 test USDC economics and the over-collateralization requirement.

**Product name:** FlightOn (previous draft name FlightSure has been replaced throughout this project).
