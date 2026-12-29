# Supermarket Billing System (8086 Assembly)

A menu-driven, console-based billing system written in 8086 assembly. It shows a product list, manages a shopping cart with live stock tracking, supports undo using the hardware stack, applies tiered discounts and prints a final receipt.

## Features

- **Product menu:** lists each item with its price and available stock.
- **Add to cart:** takes an item number and quantity, then shows the running total.
- **Stock check and update:** rejects quantities above the available stock and deducts stock on success.
- **Undo last item:** removes cart entries in last-in, first-out order and restores their stock.
- **Discount calculation:** applies a discount based on the total bill.
- **Final receipt:** shows purchased items, total, discount and payable amount.

## Products

| No. | Item  | Price (Tk) | Initial Stock |
|-----|-------|-----------:|--------------:|
| 1   | Rice  | 70         | 20            |
| 2   | Sugar | 120        | 15            |
| 3   | Oil   | 180        | 10            |
| 4   | Milk  | 90         | 25            |
| 5   | Bread | 50         | 30            |

## Discount Rules

| Total Amount     | Discount |
|------------------|---------:|
| Below Tk 1000    | 0%       |
| Tk 1000 – 1999   | 5%       |
| Tk 2000 or more  | 10%      |

The discount is rounded down to a whole taka.

## Getting Started

### Option 1: emu8086

1. Open `Supermarket_Billing_System.asm` in emu8086.
2. Click **Emulate**, then **Run**.

### Option 2: DOSBox with MASM or TASM

DOS limits filenames to 8 characters, so first rename the file to `BILLING.ASM`. Place it in the same folder as your assembler, mount that folder in DOSBox, then run:

```
masm BILLING.ASM;
link BILLING.OBJ;
BILLING.EXE
```

For TASM:

```
tasm BILLING.ASM
tlink BILLING.OBJ
BILLING.EXE
```

## Usage

```
------------- MAIN MENU -------------
1. Show Products
2. Add Item to Cart
3. Undo Last Item
4. Checkout and Print Receipt
5. Exit
Enter your choice:
```

Press a number key to choose an option. For item number and quantity, type the value and press **Enter**.

Example receipt after buying 5 Rice and 4 Oil:

```
============================================
              CUSTOMER RECEIPT
============================================
Item     Qty x Price = Amount
Rice     5 x Tk 70 = Tk 350
Oil      4 x Tk 180 = Tk 720
============================================
Total Amount   : Tk 1070
Discount (5%)  : Tk 53
Payable Amount : Tk 1017
============================================
     Thank you for shopping with us!
============================================
```

## How It Works

| Component | Purpose |
|-----------|---------|
| `PRINT_STR`, `NEWLINE` | Macros for console output |
| `READ_NUM` | Reads a multi-digit number, with Backspace support |
| `PRINT_NUM` | Prints an unsigned number using the stack to order its digits |
| `PRINT_NAME` | Prints an item name from the fixed-width name table |
| `SHOW_PRODUCTS` | Displays the product list |
| `GET_ITEM_INPUT` | Reads and validates item number and quantity |
| `CHECK_UPDATE_STOCK` | Verifies and deducts stock |
| `ADD_TO_BILL` / `REMOVE_FROM_BILL` | Updates the cart and total |
| `CALC_DISCOUNT` | Computes discount and payable amount |
| `PRINT_RECEIPT` | Prints the final bill |

### Concepts Demonstrated

- Parallel arrays with indexed addressing
- Procedures and macros
- Stack operations (`PUSH` / `POP`) for undo and number printing
- 16-bit multiplication and division
- Keyboard input and screen output through DOS interrupt `INT 21H`

## Limitations

- Data is held in memory only, so stock resets each time the program runs.
- The program exits after checkout.
- The cart holds up to 20 entries.
- The product list is fixed in the source code.
