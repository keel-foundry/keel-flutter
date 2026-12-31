# Blueprint

How the app must be: every screen, how they connect and what each one looks like.

Example for a store app. Replace everything below with your own screens.

## Map

```mermaid
flowchart TD
  start([Opens the app]) --> home[Home]
  home --> search[Search]
  home --> product[Product]
  search --> product
  product --> cart[Cart]
  cart --> payment[Payment]
  payment --> done[Order placed]
  done --> home
```

## Screens

### Product

| | |
| --- | --- |
| **For** | Decide whether to buy |
| **Has** | Pictures, name, price, description, quantity |
| **Main action** | Add to the cart |
| **Leads to** | Cart |
| **Comes from** | Home, Search |
| **Empty** | Does not happen |
| **Loading** | Shape of the page in gray |
| **Error** | Message and a button to try again |
| **Status** | Planned, in the first version |

Layout: `blueprint/product.png`

## Journeys

### Buy a product

1. Opens the app and sees Home
2. Taps Search and writes a name
3. Taps a product, then adds it to the cart
4. Opens the cart and pays
5. Sees that the order was placed

## Open questions

| Question | Who decides |
| --- | --- |
| Can someone buy without an account? | Owner |
