bits 16
org 0x500
	cld
	; clear segment registers
	xor ax, ax
	mov ss, ax
	mov ds, ax
	mov es, ax
	mov fs, ax
	mov gs, ax

	xor sp, sp ; set up stack
	mov ax, 4 ; high: set video mode
	          ; low: 320x200 pixels, 4 colors - black cyan magenta white
	int 0x10

	; zero buffer
	mov cx, 8000
	mov di, memory
	xor ax, ax
	rep stosb

	; draw cursor
	mov al, 2 ; magenta
	mov cx, word [cursorx]
	mov dx, word [cursory]
	call drawcell
loop:
	; copy buffer
	mov cx, 8000
	mov si, memory
	lea di, [memory + 8000]
	rep movsb

	call handlekeyboard

	; draw board
	xor bp, bp ; x
	xor di, di ; y
.1:
	; get previous state of cell
	lea si, [memory + 8000]
	mov ax, bp
	mov bx, di
	call cellat
	xor ah, ah
	push ax
	; get current state of cell
	mov si, memory
	mov ax, bp
	mov bx, di
	call cellat

	pop dx
	xor dl, al ; check if cell has changed
	jz .next
	imul ax, 3
	mov cx, bp
	mov dx, di
	call drawcell
.next:
	inc bp
	cmp bp, 320 ; compare x
	jne .1

	xor bp, bp
	inc di
	cmp di, 200 ; compare y
	jne .1

	; draw cursor
	mov al, 2 ; magenta
	mov cx, word [cursorx]
	mov dx, word [cursory]
	call drawcell
	jmp loop
; reads an input from the keyboard and handles an event ascociated with it
; destroys ax, bx, cx, dx, si, di, bp
handlekeyboard:
	xor ah, ah ; read key press
	int 0x16

	cmp al, 'w' ; move up
	jne .a
	cmp word [cursory], 0
	je .ret
	call clearcursor
	dec word [cursory]
	ret
.a:
	cmp al, 'a' ; move left
	jne .s
	cmp word [cursorx], 0
	je .ret
	call clearcursor
	dec word [cursorx]
	ret
.s:
	cmp al, 's' ; move down
	jne .d
	cmp word [cursory], 199
	je .ret
	call clearcursor
	inc word [cursory]
	ret
.d:
	cmp al, 'd' ; move right
	jne .u
	cmp word [cursorx], 319
	je .ret
	call clearcursor
	inc word [cursorx]
	ret
.u:
	cmp al, 'u' ; change cell
	jne .i
	call change
	ret
.i:
	cmp al, 'i' ; advance game
	jne .j
	call advance
	ret
.j:
	cmp al, 'j' ; clear the board
	jne .ret
	xor ax, ax
	mov cx, 8000
	mov di, memory
	rep stosb
.ret:
	ret
; calculates offset of cell from beggining of buffer at x,y
; takes x@ax y@bx
; destroys ax, bx, cx
; returns byte offset@bx bit offset@cl
offsetat:
	mov cx, ax
	shr ax, 3
	and cx, 7
	imul bx, 40
	add bx, ax
	ret
; changes cell at cursor (0 -> 1, 1 -> 0)
; destroys ax, bx, cx, dx
change:
	mov ax, word [cursorx]
	mov bx, word [cursory]
	call offsetat
	mov al, 1
	shl al, cl
	xor byte [memory + bx], al
	ret
; sets the cell at x,y
; takes x@ax y@bx start of buffer@si
; destroys ax, bx, cx, dx
set:
	call offsetat
	mov al, 1
	shl al, cl
	or byte [si + bx], al
	ret
; clears the cell at x,y
; takes x@ax y@bx start of buffer@si
; destoys ax, bx, cx, dx
clear:
	call offsetat
	mov al, 1
	shl al, cl
	not al
	and byte [si + bx], al
	ret
; retrieves cell from buffer
; takes x@ax y@bx start of buffer@si
; destroys ah bx, cx, dx
; preserves si
; returns cell@al
cellat:
	call offsetat
	mov al, byte [si + bx]
	shr al, cl
	and ax, 1
	ret
; draws a cell at coordinates
; takes x@cx y@dx color@al
; preserves cx, dx, al, bl
; destroys ah, bh
drawcell:
	mov ah, 0xc ; write graphics pixel
	xor bh, bh ; page number
	int 0x10
	ret
; clears the cursor from the screen overwriting it with a corresponding cell
; destroys ax, bx, cx, dx, si
clearcursor:
	mov si, memory
	mov ax, word [cursorx]
	mov bx, word [cursory]
	call cellat
	xor ah, ah
	imul ax, 3
	mov cx, word [cursorx]
	mov dx, word [cursory]
	call drawcell
	ret
; advances the game
; expects memory - memory+8000 to have the current state and
; memory+8000 - memory+16000 to have a copy of it
; destroys ax bx cx dx si di bp
advance:
	xor bp, bp ; x
	xor di, di ; y
	mov dh, -1 ; x offset
	mov dl, -1 ; y offset
.loopcells:
	lea si, [memory + 8000]
	push 0 ; neighbor count
.loopneighbors:
	mov ax, bp
	movsx cx, dh
	add ax, cx
	mov bx, di
	movsx cx, dl
	add bx, cx

	; bounds check
	cmp ax, -1
	je .next
	cmp ax, 320
	je .next
	cmp bx, -1
	je .next
	cmp bx, 200
	je .next

	call cellat
	pop bx ; get neighbor count for current cell
	xor ah, ah
	add bx, ax
	push bx
.next:
	inc dh
	cmp dh, 2 ; compare x offset
	jne .loopneighbors

	mov dh, -1
	inc dl
	cmp dl, 2 ; compare y offset
	jne .loopneighbors
	
	mov dl, -1
	; calculate new state for cell
	; From Wikipedia, the free encyclopedia:
	;     To avoid decisions and branches in the counting loop, the rules can be
	;     rearranged  from an egocentric approach of the inner field regarding
	;     its neighbours to a scientific observer's viewpoint: if the sum of all
	;     nine fields in a given neighbourhood is three, the inner field state
	;     for the next generation will be life; if the all-field sum is four,
	;     the inner field retains its current state; and every other sum sets
	;     the inner field to death.
	pop ax ; get neighbor count
	cmp ax, 4 ; cell will remain the same
	je .endcalculation
	cmp ax, 3 ; cell becomes live
	mov ax, bp ; mov does not affect flags
	mov bx, di
	mov si, memory
	jne .clearcell
	call set
	jmp .endcalculation
.clearcell:
	; cell dies
	call clear

.endcalculation:
	inc bp
	cmp bp, 320 ; compare x
	jne .loopcells

	xor bp, bp
	inc di
	cmp di, 200 ; compare y
	jne .loopcells
	ret
cursorx: dw 0
cursory: dw 0
memory:
	; The next 16000 bytes will be used for storing the state of the game.
	; Each byte holds the state of 8 cells and there are 320 columns and 200 
	; rows which means that for a single row 40 bytes are needed and for a full 
	; buffer 8000 bytes are needed. Two buffers are stored so that computing
	; state is easier. In each byte the least significant bit coresponds to
	; the first cell in an octet, this is done for implementation simplicity.
