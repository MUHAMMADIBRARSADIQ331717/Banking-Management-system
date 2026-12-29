.MODEL SMALL
.STACK 100H

.DATA
    welcome_msg      DB '===================================', 13, 10
                     DB '    BANKING MANAGEMENT SYSTEM', 13, 10
                     DB '===================================', 13, 10, '$'
    
    menu_msg         DB 13, 10, '1. Create Account'
                     DB 13, 10, '2. Deposit Money'
                     DB 13, 10, '3. Withdraw Money'
                     DB 13, 10, '4. Check Balance'
                     DB 13, 10, '5. View Account Holder'
                     DB 13, 10, '6. Exit'
                     DB 13, 10, 'Enter choice: $'

    name_prompt      DB 13, 10, 'Enter account holder name: $'
    deposit_prompt   DB 13, 10, 'Enter amount to deposit: $'
    withdraw_prompt  DB 13, 10, 'Enter amount to withdraw: $'
    balance_msg      DB 13, 10, 'Current Balance: $'
    holder_msg       DB 13, 10, 'Account Holder: $'
    
    insufficient_msg DB 13, 10, 'Insufficient balance!', 13, 10, '$'
    success_deposit  DB 13, 10, 'Deposit successful!', 13, 10, '$'
    success_withdraw DB 13, 10, 'Withdrawal successful!', 13, 10, '$'
    account_created  DB 13, 10, 'Account created successfully!', 13, 10, '$'
    no_account_msg   DB 13, 10, 'No account found! Please create an account first.', 13, 10, '$'
    invalid_choice   DB 13, 10, 'Invalid choice! Try again.', 13, 10, '$'
    exit_msg         DB 13, 10, 'Thank you for using our Banking System!', 13, 10, '$'
    newline          DB 13, 10, '$'

    ; Variables (replaces .bss section)
    account_exists   DB 0
    balance          DW 0       ; 16-bit integer for balance
    
    ; Buffers for DOS input
    name_buf         DB 50, ?, 50 DUP('$')
    amount_buf       DB 6, ?, 6 DUP('$')
    num_str          DB 7 DUP('$')

.CODE
MAIN PROC
    MOV AX, @DATA
    MOV DS, AX

    ; Print welcome banner
    MOV AH, 09H
    LEA DX, welcome_msg
    INT 21H

MAIN_LOOP:
    ; Print menu
    MOV AH, 09H
    LEA DX, menu_msg
    INT 21H

    ; Read user choice
    MOV AH, 01H
    INT 21H
    MOV BL, AL          ; Save choice to BL

    ; Process choices
    CMP BL, '1'
    JE TARGET_CREATE
    CMP BL, '2'
    JE TARGET_DEPOSIT
    CMP BL, '3'
    JE TARGET_WITHDRAW
    CMP BL, '4'
    JE TARGET_BALANCE
    CMP BL, '5'
    JE TARGET_HOLDER
    CMP BL, '6'
    JE TARGET_EXIT

    ; Invalid option
    MOV AH, 09H
    LEA DX, invalid_choice
    INT 21H
    JMP MAIN_LOOP

; Trampolines to prevent "Relative jump out of range" errors
TARGET_CREATE:   JMP CREATE_ACCOUNT
TARGET_DEPOSIT:  JMP DEPOSIT
TARGET_WITHDRAW: JMP WITHDRAW
TARGET_BALANCE:  JMP CHECK_BALANCE
TARGET_HOLDER:   JMP VIEW_HOLDER
TARGET_EXIT:     JMP EXIT_PROGRAM

; ------------------ CREATE ACCOUNT ------------------
CREATE_ACCOUNT:
    MOV AH, 09H
    LEA DX, name_prompt
    INT 21H

    ; Read string input
    MOV AH, 0AH
    LEA DX, name_buf
    INT 21H

    MOV ACCOUNT_EXISTS, 1
    MOV BALANCE, 0

    MOV AH, 09H
    LEA DX, account_created
    INT 21H
    JMP MAIN_LOOP

; ------------------ DEPOSIT ------------------
DEPOSIT:
    CMP ACCOUNT_EXISTS, 0
    JE TARGET_NO_ACCOUNT

    MOV AH, 09H
    LEA DX, deposit_prompt
    INT 21H

    MOV AH, 0AH
    LEA DX, amount_buf
    INT 21H

    LEA SI, amount_buf + 2
    CALL STR_TO_INT      ; Result in AX
    
    ADD BALANCE, AX

    MOV AH, 09H
    LEA DX, success_deposit
    INT 21H
    JMP MAIN_LOOP

TARGET_NO_ACCOUNT: JMP NO_ACCOUNT

; ------------------ WITHDRAW ------------------
WITHDRAW:
    CMP ACCOUNT_EXISTS, 0
    JE TARGET_NO_ACCOUNT

    MOV AH, 09H
    LEA DX, withdraw_prompt
    INT 21H

    MOV AH, 0AH
    LEA DX, amount_buf
    INT 21H

    LEA SI, amount_buf + 2
    CALL STR_TO_INT      ; Result in AX

    CMP BALANCE, AX
    JB INSUFFICIENT_BALANCE

    SUB BALANCE, AX

    MOV AH, 09H
    LEA DX, success_withdraw
    INT 21H
    JMP MAIN_LOOP

INSUFFICIENT_BALANCE:
    MOV AH, 09H
    LEA DX, insufficient_msg
    INT 21H
    JMP MAIN_LOOP

; ------------------ CHECK BALANCE ------------------
CHECK_BALANCE:
    CMP ACCOUNT_EXISTS, 0
    JE TARGET_NO_ACCOUNT

    MOV AH, 09H
    LEA DX, balance_msg
    INT 21H

    MOV AX, BALANCE
    CALL INT_TO_STR
    JMP MAIN_LOOP

; ------------------ VIEW ACCOUNT HOLDER ------------------
VIEW_HOLDER:
    CMP ACCOUNT_EXISTS, 0
    JE TARGET_NO_ACCOUNT

    MOV AH, 09H
    LEA DX, holder_msg
    INT 21H

    ; Print name from DOS buffered input
    MOV AH, 09H
    LEA DX, name_buf + 2
    INT 21H
    
    ; Clean string formatting ending
    MOV BL, [name_buf + 1]
    XOR BH, BH
    MOV [name_buf + 2 + BX], '$'
    
    MOV AH, 09H
    LEA DX, newline
    INT 21H
    JMP MAIN_LOOP

; ------------------ NO ACCOUNT ------------------
NO_ACCOUNT:
    MOV AH, 09H
    LEA DX, no_account_msg
    INT 21H
    JMP MAIN_LOOP

; ------------------ EXIT ------------------
EXIT_PROGRAM:
    MOV AH, 09H
    LEA DX, exit_msg
    INT 21H

    MOV AH, 4CH
    INT 21H

; ==========================================================
;                      HELPER FUNCTIONS
; ==========================================================

STR_TO_INT PROC
    XOR AX, AX
    XOR CX, CX
.NEXT_DIGIT:
    MOV CL, [SI]
    CMP CL, 13           ; DOS Carriage Return
    JE .DONE
    CMP CL, '$'
    JE .DONE
    SUB CL, '0'
    MOV BX, 10
    MUL BX
    ADD AX, CX
    INC SI
    JMP .NEXT_DIGIT
.DONE:
    RET
STR_TO_INT ENDP

INT_TO_STR PROC
    MOV BX, 10
    LEA SI, num_str + 5
    MOV BYTE PTR [SI], '$'
.LOOP_INT:
    XOR DX, DX
    DIV BX
    ADD DL, '0'
    DEC SI
    MOV [SI], DL
    CMP AX, 0
    JNE .LOOP_INT

    MOV AH, 09H
    MOV DX, SI
    INT 21H
    RET
INT_TO_STR ENDP

MAIN ENDP
END MAIN