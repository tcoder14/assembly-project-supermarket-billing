;  SUPERMARKET BILLING SYSTEM  
;  Feature 1  Product Menu Display        
;  Feature 2 Add Item to Cart            
;  Feature 3  Stock Check and Update     
;  Feature 4  Undo Last Item (Stack)      
;  Feature 5  Discount Calculation        
;  Feature 6  Final Receipt               

.MODEL SMALL

; Prints a $-terminated string. MSG = name of the string variable
PRINT_STR MACRO MSG
    PUSH AX
    PUSH DX
    LEA DX, MSG
    MOV AH, 9
    INT 21H
    POP DX
    POP AX
ENDM

; Moves the cursor to the next line (Carriage Return + Line Feed)
NEWLINE MACRO
    PUSH AX
    PUSH DX
    MOV AH, 2
    MOV DL, 0DH
    INT 21H
    MOV DL, 0AH
    INT 21H
    POP DX
    POP AX
ENDM

.STACK 100H

.DATA
ITEM_COUNT  DW 5

; Every name is exactly 10 bytes (9 characters + '$'),
; so name of item i starts at ITEM_NAMES + i*10
ITEM_NAMES  DB 'Rice     $'
            DB 'Sugar    $'
            DB 'Oil      $'
            DB 'Milk     $'
            DB 'Bread    $'

PRICE       DW 70, 120, 180, 90, 50     ; price of each item (Tk)
STOCK       DW 20, 15, 10, 25, 30       ; available stock of each item
SOLD        DW 5 DUP(0)                 ; quantity of each item in cart

; Bill variables 
TOTAL       DW 0
SUBTOTAL    DW 0
DISC_RATE   DW 0
DISCOUNT    DW 0
PAYABLE     DW 0
CART_COUNT  DW 0        ; how many cart entries are saved on the stack
MAX_CART    DW 20       ; each entry uses 4 bytes of the 256-byte stack
TEN         DW 10
HUNDRED     DW 100

; Messages 
LINE_MSG    DB '============================================$'
TITLE_MSG   DB '         SUPERMARKET BILLING SYSTEM$'

MENU_MSG    DB '------------- MAIN MENU -------------',0DH,0AH
            DB '1. Show Products',0DH,0AH
            DB '2. Add Item to Cart',0DH,0AH
            DB '3. Undo Last Item',0DH,0AH
            DB '4. Checkout and Print Receipt',0DH,0AH
            DB '5. Exit',0DH,0AH
            DB 'Enter your choice: $'

PROD_HEAD   DB 'Available Products:$'
DOT_MSG     DB '. $'
TK_MSG      DB 'Tk $'
STOCK_MSG   DB '    Stock: $'
OFFER_MSG   DB 'Offer: 5% off on Tk 1000+, 10% off on Tk 2000+$'

ASK_ITEM    DB 'Enter item number (1-5): $'
ASK_QTY     DB 'Enter quantity: $'
INVALID_MSG DB 'Invalid input! Please try again.$'
NOSTOCK_MSG DB 'Sorry! Not enough stock. Available: $'
FULL_MSG    DB 'Cart is full! Undo or checkout first.$'
EMPTY_MSG   DB 'Cart is empty!$'
ADDED_MSG   DB 'Added   : $'
REMOVED_MSG DB 'Undo done, removed : $'
QTY_MSG     DB ' x $'
SUB_MSG     DB '   Amount: Tk $'
CURTOT_MSG  DB 'Current Total: Tk $'

REC_TITLE   DB '              CUSTOMER RECEIPT$'
REC_HEAD    DB 'Item     Qty x Price = Amount$'
XTK_MSG     DB ' x Tk $'
EQ_MSG      DB ' = Tk $'
TOTAL_MSG   DB 'Total Amount   : Tk $'
DISC_MSG1   DB 'Discount ($'
DISC_MSG2   DB '%)  : Tk $'
PAY_MSG     DB 'Payable Amount : Tk $'
THANK_MSG   DB '     Thank you for shopping with us!$'
BYE_MSG     DB 'Exiting... Goodbye!$'

.CODE
MAIN PROC
    ; initialize DS
    MOV AX, @DATA
    MOV DS, AX

    PRINT_STR LINE_MSG
    NEWLINE
    PRINT_STR TITLE_MSG
    NEWLINE
    PRINT_STR LINE_MSG
    NEWLINE

MENU_LOOP:
    NEWLINE
    PRINT_STR MENU_MSG
    MOV AH, 1                   ; read the choice (single character)
    INT 21H                     ; choice is now in AL
    NEWLINE
    NEWLINE

    CMP AL, '1'
    JNE CHECK_2
    CALL SHOW_PRODUCTS          ; Feature 1
    JMP MENU_LOOP
CHECK_2:
    CMP AL, '2'
    JNE CHECK_3
    JMP ADD_ITEM                ; Feature 2 + 3
CHECK_3:
    CMP AL, '3'
    JNE CHECK_4
    JMP UNDO_ITEM               ; Feature 4
CHECK_4:
    CMP AL, '4'
    JNE CHECK_5
    JMP CHECKOUT                ; Feature 5 + 6
CHECK_5:
    CMP AL, '5'
    JNE WRONG_CHOICE
    JMP EXIT_OPTION
WRONG_CHOICE:
    PRINT_STR INVALID_MSG
    NEWLINE
    JMP MENU_LOOP

;Feature 2: ADD ITEM 
; The cart entry (item index, quantity) is PUSHed here in MAIN,
; not inside a procedure, because RET of a procedure would pop it.

ADD_ITEM:
    MOV AX, CART_COUNT
    CMP AX, MAX_CART            ; is the cart (stack) full?
    JL ADD_OK
    PRINT_STR FULL_MSG
    NEWLINE
    JMP MENU_LOOP
ADD_OK:
    CALL GET_ITEM_INPUT         ; returns SI = index*2, BX = qty, AL = 1 valid
    CMP AL, 1
    JNE ADD_END
    CALL CHECK_UPDATE_STOCK     ; Feature 3, returns AL = 1 if stock ok
    CMP AL, 1
    JNE ADD_END
    CALL ADD_TO_BILL            ; update TOTAL and SOLD, show message
    PUSH SI                     ; save item index for undo
    PUSH BX                     ; save quantity for undo
    INC CART_COUNT
ADD_END:
    JMP MENU_LOOP

; Feature 4: UNDO LAST ITEM
 
UNDO_ITEM:
    CMP CART_COUNT, 0           ; nothing on the stack?
    JNE UNDO_OK
    PRINT_STR EMPTY_MSG
    NEWLINE
    JMP MENU_LOOP
UNDO_OK:
    POP BX                      ; quantity (pushed last, so popped first - LIFO)
    POP SI                      ; item index
    DEC CART_COUNT
    CALL REMOVE_FROM_BILL       ; give stock back, reduce TOTAL
    JMP MENU_LOOP

; CHECKOUT: Feature 5 + 6 

CHECKOUT:
    CMP TOTAL, 0
    JNE CHECKOUT_OK
    PRINT_STR EMPTY_MSG
    NEWLINE
    JMP MENU_LOOP
CHECKOUT_OK:
    CALL CALC_DISCOUNT          ; Feature 5
    CALL PRINT_RECEIPT          ; Feature 6
    JMP EXIT_PROGRAM

EXIT_OPTION:
    PRINT_STR BYE_MSG
    NEWLINE

EXIT_PROGRAM:
    ; exit to DOS
    MOV AX, 4C00H
    INT 21H
MAIN ENDP


; READ_NUM : reads a multi-digit number from the keyboard.
;            Input ends with Enter. Backspace removes the last digit.
; Output   : AX = the number

READ_NUM PROC
    PUSH BX
    PUSH CX
    PUSH DX
    MOV BX, 0                   ; BX = number built so far
READ_NEXT:
    MOV AH, 1
    INT 21H
    CMP AL, 0DH                 ; Enter pressed?
    JE READ_DONE
    CMP AL, 08H                 ; Backspace pressed?
    JE READ_BACK
    CMP AL, '0'                 ; not a digit -> ignore
    JL READ_NEXT
    CMP AL, '9'
    JG READ_NEXT
    SUB AL, 30H                 ; ASCII -> digit
    MOV CL, AL
    MOV CH, 0                   ; CX = digit
    MOV AX, BX
    MUL TEN                     ; AX = BX * 10
    CMP DX, 0 
    JNE READ_OVERFLOW
    ADD AX, CX                  ; AX = BX * 10 + digit
    JC READ_OVERFLOW
    MOV BX, AX
    JMP READ_NEXT
READ_BACK:
    MOV AX, BX
    MOV DX, 0
    DIV TEN                     ; drop the last digit
    MOV BX, AX
    MOV AH, 2                   ; erase the character on the screen
    MOV DL, ' '
    INT 21H
    MOV DL, 08H
    INT 21H
    JMP READ_NEXT   
READ_OVERFLOW:
    MOV BX, 0 
READ_DONE:
    MOV AX, BX
    POP DX
    POP CX
    POP BX
    RET
READ_NUM ENDP

; PRINT_NUM : prints the number in AX (0 - 65535).
;             Digits come out of DIV in reverse order, so they are
;             PUSHed on the stack and POPped back in the right order.

PRINT_NUM PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    MOV CX, 0                   ; digit counter
    MOV BX, 10
DIVIDE_LOOP:
    MOV DX, 0
    DIV BX                      ; AX = AX / 10, DX = remainder (last digit)
    PUSH DX                     ; save the digit on the stack
    INC CX
    CMP AX, 0
    JNE DIVIDE_LOOP
PRINT_LOOP:
    POP DX                      ; get digits back in correct order
    ADD DL, 30H                 ; digit -> ASCII
    MOV AH, 2
    INT 21H
    LOOP PRINT_LOOP
    POP DX
    POP CX
    POP BX
    POP AX
    RET
PRINT_NUM ENDP


; PRINT_NAME : prints the name of an item.
; Input      : SI = item index * 2  (index used for the word arrays)
;              Name offset = ITEM_NAMES + index*10 = ITEM_NAMES + SI*5

PRINT_NAME PROC
    PUSH AX
    PUSH BX
    PUSH DX
    MOV AX, SI
    MOV BX, 5
    MUL BX                      ; AX = SI * 5
    LEA DX, ITEM_NAMES
    ADD DX, AX                  ; DX = address of this item's name
    MOV AH, 9
    INT 21H
    POP DX
    POP BX
    POP AX
    RET
PRINT_NAME ENDP



;              Feature 1: PRODUCT MENU DISPLAY 

SHOW_PRODUCTS PROC
    PUSH AX
    PUSH CX
    PUSH SI
    PUSH DI
    PRINT_STR PROD_HEAD
    NEWLINE
    MOV CX, ITEM_COUNT          ; loop once for every item
    MOV SI, 0                   ; index into the word arrays
    MOV DI, 1                   ; item number shown to the user
SHOW_LOOP:
    MOV AX, DI
    CALL PRINT_NUM
    PRINT_STR DOT_MSG
    CALL PRINT_NAME
    PRINT_STR TK_MSG
    MOV AX, PRICE[SI]           ; indexed addressing
    CALL PRINT_NUM
    PRINT_STR STOCK_MSG
    MOV AX, STOCK[SI]
    CALL PRINT_NUM
    NEWLINE
    ADD SI, 2                   ; next word element
    INC DI
    LOOP SHOW_LOOP
    NEWLINE
    PRINT_STR OFFER_MSG
    NEWLINE
    POP DI
    POP SI
    POP CX
    POP AX
    RET
SHOW_PRODUCTS ENDP


;              Feature 2: ADD ITEM TO CART 

; GET_ITEM_INPUT : asks for item number and quantity and checks them.
; Output : AL = 1 if valid (SI = index*2, BX = quantity), AL = 0 if not

GET_ITEM_INPUT PROC
    PRINT_STR ASK_ITEM
    CALL READ_NUM
    NEWLINE
    CMP AX, 1                   ; item number must be 1 to ITEM_COUNT
    JL INPUT_BAD
    CMP AX, ITEM_COUNT
    JG INPUT_BAD
    DEC AX                      ; item 1 -> index 0
    ADD AX, AX                  ; index * 2 (word array)
    MOV SI, AX
    PRINT_STR ASK_QTY
    CALL READ_NUM
    NEWLINE
    CMP AX, 1                   ; quantity must be at least 1
    JL INPUT_BAD
    MOV BX, AX
    MOV AL, 1
    RET
INPUT_BAD:
    PRINT_STR INVALID_MSG
    NEWLINE
    MOV AL, 0
    RET
GET_ITEM_INPUT ENDP


; ADD_TO_BILL : amount = PRICE[SI] * qty, added to TOTAL and SOLD.
; Input : SI = index*2, BX = quantity

ADD_TO_BILL PROC
    PUSH AX
    PUSH DX
    MOV AX, PRICE[SI]
    MUL BX                      ; AX = price * quantity
    MOV SUBTOTAL, AX
    ADD TOTAL, AX
    ADD SOLD[SI], BX
    PRINT_STR ADDED_MSG
    CALL PRINT_NAME
    PRINT_STR QTY_MSG
    MOV AX, BX
    CALL PRINT_NUM
    PRINT_STR SUB_MSG
    MOV AX, SUBTOTAL
    CALL PRINT_NUM
    NEWLINE
    PRINT_STR CURTOT_MSG
    MOV AX, TOTAL
    CALL PRINT_NUM
    NEWLINE
    POP DX
    POP AX
    RET
ADD_TO_BILL ENDP


;              Feature 3: STOCK CHECK AND UPDATE 
; Input  : SI = index*2, BX = quantity wanted
; Output : AL = 1 if stock is enough (stock is reduced), AL = 0 if not

CHECK_UPDATE_STOCK PROC
    MOV AX, STOCK[SI]
    CMP BX, AX                  ; wanted quantity > available stock?
    JG STOCK_FAIL
    SUB STOCK[SI], BX           ; update the stock array
    MOV AL, 1
    RET
STOCK_FAIL:
    PRINT_STR NOSTOCK_MSG
    MOV AX, STOCK[SI]
    CALL PRINT_NUM
    NEWLINE
    MOV AL, 0
    RET
CHECK_UPDATE_STOCK ENDP


;              Feature 4: UNDO LAST ITEM 
; Input : SI = index*2, BX = quantity  (both POPped from the stack)

REMOVE_FROM_BILL PROC
    PUSH AX
    PUSH DX
    ADD STOCK[SI], BX           ; give the stock back
    SUB SOLD[SI], BX            ; remove from cart
    MOV AX, PRICE[SI]
    MUL BX                      ; amount of this entry
    MOV SUBTOTAL, AX
    SUB TOTAL, AX               ; remove from the bill
    PRINT_STR REMOVED_MSG
    CALL PRINT_NAME
    PRINT_STR QTY_MSG
    MOV AX, BX
    CALL PRINT_NUM
    PRINT_STR SUB_MSG
    MOV AX, SUBTOTAL
    CALL PRINT_NUM
    NEWLINE
    PRINT_STR CURTOT_MSG
    MOV AX, TOTAL
    CALL PRINT_NUM
    NEWLINE
    POP DX
    POP AX
    RET
REMOVE_FROM_BILL ENDP


;              Feature 5: DISCOUNT CALCULATION 
; TOTAL >= 2000 -> 10%,  TOTAL >= 1000 -> 5%,  otherwise 0%
; DISCOUNT = TOTAL * DISC_RATE / 100,  PAYABLE = TOTAL - DISCOUNT

CALC_DISCOUNT PROC
    PUSH AX
    PUSH DX
    MOV AX, TOTAL
    CMP AX, 2000
    JGE RATE_10
    CMP AX, 1000
    JGE RATE_5
    MOV DISC_RATE, 0
    JMP FIND_DISCOUNT
RATE_10:
    MOV DISC_RATE, 10
    JMP FIND_DISCOUNT
RATE_5:
    MOV DISC_RATE, 5
FIND_DISCOUNT:
    MOV AX, TOTAL
    MUL DISC_RATE               ; DX:AX = TOTAL * rate (word multiplication)
    DIV HUNDRED                 ; AX = DX:AX / 100
    MOV DISCOUNT, AX
    MOV AX, TOTAL
    SUB AX, DISCOUNT
    MOV PAYABLE, AX
    POP DX
    POP AX
    RET
CALC_DISCOUNT ENDP


;              Feature 6: FINAL RECEIPT 

PRINT_RECEIPT PROC
    PUSH AX
    PUSH CX
    PUSH DX
    PUSH SI
    PRINT_STR LINE_MSG
    NEWLINE
    PRINT_STR REC_TITLE
    NEWLINE
    PRINT_STR LINE_MSG
    NEWLINE
    PRINT_STR REC_HEAD
    NEWLINE

    MOV CX, ITEM_COUNT
    MOV SI, 0
RECEIPT_LOOP:
    MOV AX, SOLD[SI]
    CMP AX, 0                   ; item not bought -> skip
    JE RECEIPT_SKIP
    CALL PRINT_NAME
    MOV AX, SOLD[SI]
    CALL PRINT_NUM
    PRINT_STR XTK_MSG
    MOV AX, PRICE[SI]
    CALL PRINT_NUM
    PRINT_STR EQ_MSG
    MOV AX, PRICE[SI]
    MUL SOLD[SI]                ; amount = price * quantity
    CALL PRINT_NUM
    NEWLINE
RECEIPT_SKIP:
    ADD SI, 2
    LOOP RECEIPT_LOOP

    PRINT_STR LINE_MSG
    NEWLINE
    PRINT_STR TOTAL_MSG
    MOV AX, TOTAL
    CALL PRINT_NUM
    NEWLINE
    PRINT_STR DISC_MSG1
    MOV AX, DISC_RATE
    CALL PRINT_NUM
    PRINT_STR DISC_MSG2
    MOV AX, DISCOUNT
    CALL PRINT_NUM
    NEWLINE
    PRINT_STR PAY_MSG
    MOV AX, PAYABLE
    CALL PRINT_NUM
    NEWLINE
    PRINT_STR LINE_MSG
    NEWLINE
    PRINT_STR THANK_MSG
    NEWLINE
    PRINT_STR LINE_MSG
    NEWLINE
    POP SI
    POP DX
    POP CX
    POP AX
    RET
PRINT_RECEIPT ENDP

END MAIN
