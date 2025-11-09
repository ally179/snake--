left equ 0
top equ 2
row equ 15
col equ 40
right equ left+col
bottom equ top+row

; Character definitions
SOLID_BLOCK equ 0DBh
OBSTACLE_CHAR equ 0B1h
POWERUP_CHAR equ 0FH
SUPER_FRUIT equ 0FEh

; Color definitions (high nibble = background, low nibble = foreground)
COLOR_SNAKE equ 0Ah      ; Bright green
COLOR_HEAD equ 0Eh       ; Yellow
COLOR_FRUIT equ 0Ch      ; Bright red
COLOR_SUPER_FRUIT equ 0Dh ; Bright magenta
COLOR_OBSTACLE equ 08h   ; Gray
COLOR_POWERUP equ 0Bh    ; Bright cyan
COLOR_BOX equ 0Fh        ; White
COLOR_TEXT equ 0Fh       ; White

.model small
.data          
    msg db "SUPER SNAKE GAME!!",0
    instructions db 0AH,0DH,"Use a, s, d and w to control your snake",0AH,0DH,"Use q anytime to quit",0DH,0AH,0AH,0DH
    instructions2 db "X = Normal fruit (+1 point)",0AH,0DH
    instructions3 db 0FEh," = Super fruit (+3 points)",0AH,0DH
    instructions4 db 0B1h," = Obstacles (deadly!)",0AH,0DH
    instructions5 db 0FH," = Power-up (slow mode)",0AH,0DH,0AH,0DH
    instructions6 db "Press any key to continue$"
    quitmsg db "Thanks for playing! hope you enjoyed",0
    gameovermsg db "OOPS!! your snake died! :P ", 0
    scoremsg db "Score: ",0
    powerupmsg db " [POWER MODE!]",0
    playagainmsg db 0AH,0DH,"Play again? (Y/N)$" 
    
    head db '^',10,10
    body db SOLID_BLOCK,10,11, 3*15 DUP(0)
    segmentcount db 1
    fruitactive db 1
    fruitx db 8
    fruity db 8
    fruittype db 0
    gameover db 0
    quit db 0   
    delaytime dw 4000     ; Start slower for better control
    
    obstaclecount db 0
    obstacles db 10*3 DUP(0)
    powerupactive db 0
    powerupx db 0
    powerupy db 0
    powerupmode db 0
    poweruptimer db 0
    score dw 0

.stack
    dw   128  dup(0)

.code

main proc far
    mov ax, @data
    mov ds, ax 
    
    mov ax, 0b800H
    mov es, ax
    
    mov ax, 0003H
    int 10H
    
    lea bx, msg
    mov dx,00
    call writestringat
    
    lea dx, instructions
    mov ah, 09H
    int 21h
    lea dx, instructions2
    mov ah, 09H
    int 21h
    lea dx, instructions3
    mov ah, 09H
    int 21h
    lea dx, instructions4
    mov ah, 09H
    int 21h
    lea dx, instructions5
    mov ah, 09H
    int 21h
    lea dx, instructions6
    mov ah, 09H
    int 21h
    
    mov ah, 07h
    int 21h
    
    mov ax, 0003H
    int 10H
    call printbox      
    
    mov segmentcount, 1
    mov fruitactive, 1
    mov gameover, 0
    mov quit, 0
    mov delaytime, 4000
    mov head, '^'
    mov byte ptr body, SOLID_BLOCK
    mov byte ptr body+3, 0
    mov byte ptr head+1, 10
    mov byte ptr head+2, 10
    mov byte ptr body+1, 10
    mov byte ptr body+2, 11
    mov obstaclecount, 0
    mov powerupactive, 0
    mov powerupmode, 0
    mov score, 0
    
    call generateobstacles

mainloop:       
    call delay             
    lea bx, msg
    mov dx, 00
    call writestringat
    
    call updatepowerup
    call shiftsnake
    cmp gameover,1
    je gameover_mainloop
    
    call keyboardfunctions
    cmp quit, 1
    je quitpressed_mainloop
    call fruitgeneration
    call powerupgeneration
    call draw
    
    jmp mainloop
    
gameover_mainloop: 
    mov ax, 0003H
    int 10H
    mov delaytime, 5000
    mov dx, 0000H
    lea bx, gameovermsg
    call writestringat
    
    mov dx, 0200H
    call setcursorpos
    lea bx, scoremsg
    call writestringat
    mov dx, 0207H
    call setcursorpos
    mov ax, score
    call dispnum
    
    call delay    
    
    lea dx, playagainmsg
    mov ah, 09h
    int 21h
    
    mov ah, 00h
    int 16h
    
    cmp al, 'y'
    je restart_game
    cmp al, 'Y'
    je restart_game
    
    jmp quit_mainloop    
    
restart_game:
    jmp main
    
quitpressed_mainloop:
    mov ax, 0003H
    int 10H    
    mov delaytime, 5000
    mov dx, 0000H
    lea bx, quitmsg
    call writestringat
    call delay    
    jmp quit_mainloop    

quit_mainloop:
    mov ax, 0003H
    int 10h    
    mov ax, 4c00h
    int 21h  

delay proc 
    push cx
    push dx
    
    mov cx, delaytime
    
delay_loop:
    push cx
    mov cx, 100
inner_loop:
    loop inner_loop
    pop cx
    loop delay_loop
    
    pop dx
    pop cx
    ret
delay endp

updatepowerup proc
    cmp powerupmode, 0
    je no_powerup_update
    
    inc poweruptimer
    cmp poweruptimer, 25
    jl no_powerup_update
    
    mov powerupmode, 0
    mov poweruptimer, 0
    
no_powerup_update:
    ret
updatepowerup endp

generateobstacles proc
    mov obstaclecount, 3
    lea di, obstacles
    mov cx, 3
    
gen_obs_loop:
    push cx
    
    mov ah, 00
    int 1Ah
    
    push dx
    mov ax, dx
    xor dx, dx
    xor bh, bh
    mov bl, row
    sub bl, 2
    div bx
    mov byte ptr [di+2], dl
    add byte ptr [di+2], top
    inc byte ptr [di+2]
    
    pop ax
    mov bl, col
    sub bl, 2
    xor bh, bh
    xor dx, dx
    div bx
    mov byte ptr [di+1], dl
    add byte ptr [di+1], left
    inc byte ptr [di+1]
    
    mov byte ptr [di], OBSTACLE_CHAR
    
    add di, 3
    pop cx
    loop gen_obs_loop
    
    ret
generateobstacles endp

powerupgeneration proc
    cmp powerupactive, 1
    je ret_powerupactive
    
    mov ah, 00
    int 1Ah
    test dl, 00011111b
    jnz ret_powerupactive
    
    push dx
    mov ax, dx
    xor dx, dx
    xor bh, bh
    mov bl, row
    sub bl, 2
    div bx
    mov powerupy, dl
    inc powerupy
    add powerupy, top
    
    pop ax
    mov bl, col
    sub bl, 2
    xor bh, bh
    xor dx, dx
    div bx
    mov powerupx, dl
    inc powerupx
    add powerupx, left
    
    mov dh, powerupy
    mov dl, powerupx
    call readcharat
    cmp bl, 0
    jne ret_powerupactive
    
    mov powerupactive, 1
    
ret_powerupactive:
    ret
powerupgeneration endp
   
fruitgeneration proc
    mov ch, fruity
    mov cl, fruitx
regenerate:
    
    cmp fruitactive, 1
    jne start_regen
    jmp ret_fruitactive
    
start_regen:
    mov ah, 00
    int 1Ah

    push dx
    mov ax, dx
    xor dx, dx
    xor bh, bh
    mov bl, row
    dec bl
    div bx
    mov fruity, dl
    inc fruity
    
    pop ax
    mov bl, col
    dec bl
    xor bh, bh
    xor dx, dx
    div bx
    mov fruitx, dl
    inc fruitx
    
    cmp fruitx, cl
    jne nevermind
    cmp fruity, ch
    je regen_again
nevermind:
    mov al, fruitx
    ror al,1
    jnc do_offset
regen_again:
    jmp regenerate
    
do_offset:
    add fruity, top
    add fruitx, left 
    
    mov ah, 00
    int 1Ah
    and dl, 00000011b
    cmp dl, 3
    jne normal_fruit
    mov fruittype, 1
    jmp check_collision
normal_fruit:
    mov fruittype, 0
    
check_collision:
    mov dh, fruity
    mov dl, fruitx
    call readcharat
    cmp bl, SOLID_BLOCK
    jne check_obs
    jmp regenerate
check_obs:
    cmp bl, OBSTACLE_CHAR
    jne check_up
    jmp regenerate
check_up:
    cmp bl, '^'
    jne check_left
    jmp regenerate
check_left:
    cmp bl, '<'
    jne check_right
    jmp regenerate
check_right:
    cmp bl, '>'
    jne check_down
    jmp regenerate
check_down:
    cmp bl, 'v'
    jne ret_fruitactive
    jmp regenerate    
    
ret_fruitactive:
    ret
fruitgeneration endp

dispdigit proc
    add dl, '0'
    mov ah, 02H
    int 21H
    ret
dispdigit endp   
   
dispnum proc    
    test ax,ax
    jz retz
    xor dx, dx

    mov bx,10
    div bx

    push dx
    call dispnum  
    pop dx
    call dispdigit
    ret
retz:
    mov ah, 02  
    ret    
dispnum endp   

setcursorpos proc
    mov ah, 02H
    push bx
    mov bh,0
    int 10h
    pop bx
    ret
setcursorpos endp

draw proc
    lea bx, scoremsg
    mov dx, 0109
    call writestringat
    
    add dx, 7
    call setcursorpos
    mov ax, score
    call dispnum
    
    cmp powerupmode, 1
    jne skip_powerup_msg
    lea bx, powerupmsg
    mov dx, 010FH
    call writestringat
skip_powerup_msg:
    
    ; Draw snake head with yellow color
    lea si, head
    mov bl, ds:[si]
    mov bh, COLOR_HEAD
    mov dx, ds:[si+1]
    call writecharcolor
    
    ; Draw snake body with green color
    add si, 3
draw_loop:
    mov bl, ds:[si]
    test bl, bl
    jz out_draw
    mov bh, COLOR_SNAKE
    mov dx, ds:[si+1]
    call writecharcolor
    add si,3   
    jmp draw_loop 

out_draw:
    ; Draw fruit with color
    cmp fruittype, 1
    je draw_super_fruit
    mov bl, 'X'
    mov bh, COLOR_FRUIT
    jmp draw_fruit_char
draw_super_fruit:
    mov bl, SUPER_FRUIT
    mov bh, COLOR_SUPER_FRUIT
draw_fruit_char:
    mov dh, fruity
    mov dl, fruitx
    call writecharcolor
    mov fruitactive, 1
    
    ; Draw obstacles with gray color
    lea si, obstacles
    xor cx, cx
    mov cl, obstaclecount
draw_obstacles:
    test cx, cx
    jz draw_powerup
    mov bl, [si]
    mov bh, COLOR_OBSTACLE
    mov dx, [si+1]
    call writecharcolor
    add si, 3
    dec cx
    jmp draw_obstacles
    
draw_powerup:
    cmp powerupactive, 1
    jne skip_draw_powerup
    mov bl, POWERUP_CHAR
    mov bh, COLOR_POWERUP
    mov dh, powerupy
    mov dl, powerupx
    call writecharcolor
skip_draw_powerup:
    
    ret

draw endp

readchar proc
    mov ah, 01H
    int 16H
    jnz keybdpressed
    xor dl, dl
    ret
keybdpressed:
    mov ah, 00H
    int 16H
    mov dl,al
    ret
readchar endp                    

keyboardfunctions proc
    
    call readchar
    cmp dl, 0
    je next_14
    
    cmp dl, 'w'
    jne next_11
    cmp head, 'v'
    je next_14
    mov head, '^'
    ret
next_11:
    cmp dl, 's'
    jne next_12
    cmp head, '^'
    je next_14
    mov head, 'v'
    ret
next_12:
    cmp dl, 'a'
    jne next_13
    cmp head, '>'
    je next_14
    mov head, '<'
    ret
next_13:
    cmp dl, 'd'
    jne next_14
    cmp head, '<'
    je next_14
    mov head,'>'
next_14:    
    cmp dl, 'q'
    je quit_keyboardfunctions
    ret    
quit_keyboardfunctions:   
    inc quit
    ret
    
keyboardfunctions endp
                    
shiftsnake proc     
    mov bx, offset head
    
    xor ax, ax
    mov al, [bx]
    push ax
    inc bx
    mov ax, [bx]
    inc bx    
    inc bx
    xor cx, cx
l:      
    mov si, [bx]
    test si, [bx]
    jz outside
    inc cx     
    inc bx
    mov dx,[bx]
    mov [bx], ax
    mov ax,dx
    inc bx
    inc bx
    jmp l
    
outside:    
    
    pop ax
    
    push dx
    
    lea bx, head
    inc bx
    mov dx, [bx]
    
    cmp al, '<'
    jne next_1
    dec dl
    dec dl
    jmp done_checking_the_head
next_1:
    cmp al, '>'
    jne next_2                
    inc dl 
    inc dl
    jmp done_checking_the_head
    
next_2:
    cmp al, '^'
    jne next_3 
    dec dh               
    
    jmp done_checking_the_head
    
next_3:
    inc dh
    
done_checking_the_head:    
    mov [bx],dx
    call readcharat 
    
    cmp bl, 'X'
    je i_ate_normal_fruit
    cmp bl, SUPER_FRUIT
    je i_ate_super_fruit
    
    cmp bl, POWERUP_CHAR
    je i_got_powerup
    
    mov cx, dx
    pop dx 
    
    cmp powerupmode, 1
    je skip_obstacle_check
    cmp bl, OBSTACLE_CHAR
    je game_over
skip_obstacle_check:
    
    cmp bl, SOLID_BLOCK
    je check_powerup_collision
    mov bl, 0
    call writecharat
    mov dx, cx
    
    cmp dh, top
    je game_over
    cmp dh, bottom
    je game_over
    cmp dl,left
    je game_over
    cmp dl, right
    je game_over
    
    ret

check_powerup_collision:
    cmp powerupmode, 1
    je skip_self_collision
    jmp game_over
skip_self_collision:
    mov bl, 0
    call writecharat
    mov dx, cx
    ret
    
game_over:
    inc gameover
    ret

i_got_powerup:
    mov powerupmode, 1
    mov poweruptimer, 0
    mov powerupactive, 0
    mov cx, dx
    pop dx
    mov bl, 0
    call writecharat
    mov dx, cx
    ret

i_ate_super_fruit:
    mov cx, dx
    pop dx
    call add_segment
    call add_segment
    add score, 2
    jmp i_ate_normal_fruit_continue

i_ate_normal_fruit:
    mov cx, dx
    pop dx
    inc score
    
i_ate_normal_fruit_continue:
    call add_segment
    
    mov dh, fruity
    mov dl, fruitx
    mov bl, 0
    call writecharat
    mov fruitactive, 0
    mov dx, cx
    
    ; Gradual speed increase every 5 fruits
    mov ax, score
    xor dx, dx
    mov bx, 5
    div bx
    test dx, dx
    jnz skip_speed_change
    
    mov ax, delaytime
    cmp ax, 1000         ; Minimum speed (was 500, now slower)
    jle skip_speed_change 
    sub delaytime, 150   ; Decrease by 150 (was 200, now more gradual)
    
skip_speed_change:
    ; Add new obstacles every 7 points (less frequent)
    mov ax, score
    xor dx, dx
    mov bx, 7
    div bx
    test dx, dx
    jnz no_new_obstacle
    
    cmp obstaclecount, 10
    jge no_new_obstacle
    call add_obstacle
    
no_new_obstacle:
    ret

add_segment:
    push dx
    mov al, segmentcount
    xor ah, ah
    
    lea bx, body
    mov cx, 3
    mul cx
    
    pop dx
    add bx, ax
    mov byte ptr ds:[bx], SOLID_BLOCK
    mov [bx+1], dx
    inc segmentcount
    ret

add_obstacle:
    mov al, obstaclecount
    xor ah, ah
    mov cx, 3
    mul cx
    lea di, obstacles
    add di, ax
    
    mov ah, 00
    int 1Ah
    push dx
    mov ax, dx
    xor dx, dx
    xor bh, bh
    mov bl, row
    sub bl, 4
    div bx
    mov byte ptr [di+2], dl
    add byte ptr [di+2], top
    add byte ptr [di+2], 2
    
    pop ax
    mov bl, col
    sub bl, 4
    xor bh, bh
    xor dx, dx
    div bx
    mov byte ptr [di+1], dl
    add byte ptr [di+1], left
    add byte ptr [di+1], 2
    
    mov byte ptr [di], OBSTACLE_CHAR
    inc obstaclecount
    ret
    
shiftsnake endp
   
printbox proc
    mov dh, top
    mov dl, left
    mov cx, col
    mov bl, '*'
    mov bh, COLOR_BOX
l1:                 
    call writecharcolor
    inc dl
    loop l1
    
    mov cx, row
l2:
    call writecharcolor
    inc dh
    loop l2
    
    mov cx, col
l3:
    call writecharcolor
    dec dl
    loop l3

    mov cx, row     
l4:
    call writecharcolor    
    dec dh 
    loop l4    
    
    ret
printbox endp

; New procedure for writing character with color
writecharcolor proc
    push dx
    push ax
    
    mov ax, dx
    and ax, 0FF00H
    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1
    shr ax, 1
    
    push bx
    mov bh, 160
    mul bh 
    pop bx
    and dx, 0FFH
    shl dx,1
    add ax, dx
    mov di, ax
    
    mov es:[di], bl      ; Character
    mov es:[di+1], bh    ; Color attribute
    
    pop ax
    pop dx
    ret    
writecharcolor endp
              
writecharat proc
    push dx
    mov ax, dx
    and ax, 0FF00H
    shr ax,1
    shr ax,1
    shr ax,1
    shr ax,1
    shr ax,1
    shr ax,1
    shr ax,1
    shr ax,1
    
    
    push bx
    mov bh, 160
    mul bh 
    pop bx
    and dx, 0FFH
    shl dx,1
    add ax, dx
    mov di, ax
    mov es:[di], bl
    pop dx
    ret    
writecharat endp
            
readcharat proc
    push dx
    mov ax, dx
    and ax, 0FF00H
    shr ax,1
    shr ax,1
    shr ax,1
    shr ax,1
    shr ax,1
    shr ax,1
    shr ax,1
    shr ax,1    
    push bx
    mov bh, 160
    mul bh 
    pop bx
    and dx, 0FFH
    shl dx,1
    add ax, dx
    mov di, ax
    mov bl,es:[di]
    pop dx
    ret
readcharat endp        

writestringat proc
    push dx
    mov ax, dx
    and ax, 0FF00H
    shr ax,1
    shr ax,1
    shr ax,1
    shr ax,1
    shr ax,1
    shr ax,1
    shr ax,1
    shr ax,1
    
    push bx
    mov bh, 160
    mul bx
    
    pop bx
    and dx, 0FFH
    shl dx,1
    add ax, dx
    mov di, ax
loop_writestringat:
    
    mov al, [bx]
    test al, al
    jz exit_writestringat
    mov es:[di], al
    inc di
    inc di
    inc bx
    jmp loop_writestringat
    
    
exit_writestringat:
    pop dx
    ret
writestringat endp
     
main endp
          
end main