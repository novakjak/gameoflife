bits 16
org 0x7c00
; 	jmp start

; times 0x3e -( $ - $$ ) db 0 ; skip over bios parameter block (FAT headers)

; start:
	; set video mode and clear screen
	mov ah, 0   ; set the video mode
	mov al, 3
	int 0x10

	; read payload
	mov ax, 0
	mov es, ax
	mov ah, 0x02  ; read sectors from drive
	mov al, 1     ; sector count
	mov ch, 0     ; cylinder
	mov cl, 2     ; sector
	mov dh, 0     ; head
	mov bx, 0x500 ; destination addess
	int 0x13

	jc failedread ; if read fails carry is set

	jmp 0:0x500
failedread:
	mov ah, 0x13    ; write string
	mov al, 0       ; write mode: don't update cursor
	mov bh, 0       ; page number
	mov bl, 0xf     ; white
	mov cx, 28      ; number of characters to write
	mov dh, 0       ; row
	mov dl, 0       ; column
	mov bp, failmsg ; pointer to string
	int 0x10
failmsg:
	db 'cannot read sector from disk'

times 510 -( $ -$$ ) db 0
db 0x55, 0xaa
