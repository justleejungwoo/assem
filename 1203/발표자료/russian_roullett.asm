.386
.model flat, stdcall
.stack 4096
includelib kernel32.lib

GetTickCount PROTO
GetStdHandle PROTO, nStdHandle:DWORD
WriteConsoleA PROTO, hConsoleOutput:DWORD, lpBuffer:PTR BYTE, nNumberOfCharsToWrite:DWORD, lpNumberOfCharsWritten:PTR DWORD, lpReserved:PTR DWORD
ReadConsoleA PROTO, hConsoleInput:DWORD, lpBuffer:PTR BYTE, nNumberOfCharsToRead:DWORD, lpNumberOfCharsRead:PTR DWORD, lpReserved:PTR DWORD
ExitProcess PROTO, dwExitCode:DWORD

STD_INPUT_HANDLE  EQU -10
STD_OUTPUT_HANDLE EQU -11

.data
    hIn          DWORD ?
    hOut         DWORD ?
    charsRead    DWORD ?
    charsWritten DWORD ?

    cylinder     BYTE 6 DUP(0)   ; 0 = 빈 칸, 1 = 총알
    chamberIdx   DWORD 0         ; 현재 격발 위치 (0~5)
    inputBuf     BYTE 16 DUP(0)

    msgMenu      BYTE 13, 10, "[1] Pull Trigger  [2] Quit > ", 0
    msgSafe      BYTE "Click! Safe.", 13, 10, 0
    msgBang      BYTE "BANG! Game Over. Reloading...", 13, 10, 0

.code
; 문자열 출력 (ESI = 문자열 주소, ECX = 글자 수)
PrintMsg PROC
    push eax
    push edx
    invoke WriteConsoleA, hOut, esi, ecx, ADDR charsWritten, 0
    pop edx
    pop eax
    ret
PrintMsg ENDP

; 배열 초기화 후 난수 위치(0~5)에 총알 장전
LoadBullet PROC
    push eax
    push ebx
    push ecx
    push edx

    ; 6칸을 모두 0으로 초기화
    mov ecx, 6
    mov ebx, 0
ClearLoop:
    mov cylinder[ebx], 0
    inc ebx
    loop ClearLoop

    ; 현재 틱 값을 6으로 나눈 나머지(EDX = 0~5) 계산
    invoke GetTickCount
    mov edx, 0
    mov ebx, 6
    div ebx

    mov cylinder[edx], 1       ; 당첨 칸에 1 저장
    mov chamberIdx, 0          ; 0번 칸부터 시작

    pop edx
    pop ecx
    pop ebx
    pop eax
    ret
LoadBullet ENDP

main PROC
    invoke GetStdHandle, STD_INPUT_HANDLE
    mov hIn, eax
    invoke GetStdHandle, STD_OUTPUT_HANDLE
    mov hOut, eax

    call LoadBullet

MainLoop:
    mov esi, OFFSET msgMenu
    mov ecx, 29
    call PrintMsg

    invoke ReadConsoleA, hIn, ADDR inputBuf, 10, ADDR charsRead, 0
    mov al, inputBuf[0]

    cmp al, '2'
    je  QuitGame
    cmp al, '1'
    jne MainLoop

    ; 현재 칸 확인 (0이면 안전, 1이면 총알)
    mov ebx, chamberIdx
    cmp cylinder[ebx], 1
    je  HitBullet

    ; 안전 처리 및 다음 칸 이동
    mov esi, OFFSET msgSafe
    mov ecx, 15
    call PrintMsg

    inc chamberIdx
    cmp chamberIdx, 6
    jb  MainLoop               ; 6 미만이면 계속 진행
    call LoadBullet            ; 6칸 다 돌면 재장전
    jmp MainLoop

HitBullet:
    mov esi, OFFSET msgBang
    mov ecx, 32
    call PrintMsg
    call LoadBullet
    jmp MainLoop

QuitGame:
    invoke ExitProcess, 0
main ENDP

END main