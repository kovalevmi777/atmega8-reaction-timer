.include "m8def.inc"
.org 0x0000
   rjmp RESET       ;1. Вектор сброса
   rjmp EXT_INT0    ;2. Вектор прерывания INT0
   reti            
   reti           
   reti            
   reti            
   reti         
   reti         
   reti          
   reti           
   reti           
   reti           
   reti         
   reti            
   reti       
   reti          
   reti        
   reti        
   reti            


RESET:
   ;Инициализация стека
   ldi r16, high(RAMEND)
   out SPH, r16
   ldi r16, low(RAMEND)
   out SPL, r16
   
   ;Регистры для сложения времени реакции
   clr r24             ;Сумма, младший байт = 0
   clr r25             ;Сумма, старший байт = 0
   
   ;Выключение выходов (запираем PNP-транзисторы и гасим сегменты)
   ldi r16, 0x07       ;00000111
   out PORTB, r16
   ldi r16, 0xFB       ;11111011
   out PORTD, r16		
   
   ;Режимы работы для PB
   ldi r16, 0x1F       ;00011111
   out DDRB, r16
   ;Режимы работы для PD
   ldi r16, 0xFB       ;11111011
   out DDRD, r16
   
   ;Настройка таймера и его запуск
   ldi r16, (1<<CS12) | (1<<CS10)   ;Установка делителя 1024
   out TCCR1B, r16
   
   ldi r29, 5          ;Количество повторений эксперимента
      
WAIT_15_SEC:
   ldi r20, 2          ;Кол-во кругов по 7.5 сек
W15_LOOP:
   in r18, TCNT1L      ;Младший байт счетчика
   in r19, TCNT1H      ;Старший байт счетчика
   cpi r18, 0xE2       ;Младший байт от 58 594 тактов (7.5 сек)
   sbci r19, 0xE4      ;Старший байт от 58 594 тактов
   brlo W15_LOOP       
   
   ;Сброс таймера в 0 для следующего круга
   clr r16             
   out TCNT1H, r16     
   out TCNT1L, r16     
   dec r20             
   brne W15_LOOP       
   
   ;15 секунд прошло
   sbi PORTB, 3        ;Зажигаем первый светодиод
   
   ;Сброс таймера в 0, чтобы с нуля замерить время реакции
   clr r16
   out TCNT1H, r16
   out TCNT1L, r16
   
   ;Включение прерывания
   clr r28                        ;Очистка регистра-флага нажатия
   ldi r16, (1<<INTF0)            ;Сброс старого флага прерывания INT0
   out GIFR, r16
   ldi r16, (0<<ISC00)+(1<<ISC01)
   out MCUCR, r16
   ldi r16, (1<<INT0)
   out GIMSK, r16
   sei                            ;Глобальное разрешение прерывания
 
WAIT_BUTTON:
   tst r28             ;Проверка флага нажатия
   breq WAIT_BUTTON
   
   ;Кнопка нажата
   cli                 ;Включение запрета прерываний
   clr r16
   out GIMSK, r16      ;Отключение INT0, чтобы не срабатывало во время пауз
   sbi PORTB, 4        ;Включение второго светодиода
 
   ;Суммируем время реакции одного эксперимента с общим временем
   add r24, r18        
   adc r25, r19

   ;Если это последний эксперимент, сразу на деление
   cpi r29, 1
   breq DIVISION
   
   ;Количество повторений (2*5 секунд) и очистка таймера
   ldi r20, 2
   clr r16
   out TCNT1H, r16
   out TCNT1L, r16
;Держим оба светодиода включенными 10 секунд
WAIT_ON:
   in r18, TCNT1L       
   in r19, TCNT1H       
   cpi r18, 0x96       ;Младший байт от 39062 тактов (5 секунд)
   sbci r19, 0x98      ;Старший байт от 39062 тактов (5 секунд)
   brlo WAIT_ON           
   clr r16        
   out TCNT1H, r16       
   out TCNT1L, r16       
   dec r20               
   brne WAIT_ON           
   
   ;Выключение светодиодов
   cbi PORTB, 3
   cbi PORTB, 4

   ;Количество повторений (2*5 секунд) и очистка таймера
   ldi r20, 2
   clr r16
   out TCNT1H, r16
   out TCNT1L, r16
;Держим оба светодиода выключенными 10 секунд  
WAIT_OFF:
   in r18, TCNT1L
   in r19, TCNT1H
   cpi r18, 0x96
   sbci r19, 0x98
   brlo WAIT_OFF
   clr r16
   out TCNT1H, r16
   out TCNT1L, r16
   dec r20
   brne WAIT_OFF

   ;Эксперимент завершен
   dec r29                
   breq DIVISION          
   rjmp WAIT_15_SEC   
   
DIVISION:
   cbi PORTB, 3           ;Выключение светодиодов
   cbi PORTB, 4
   mov r22, r24           
   mov r23, r25
   clr r26                
   clr r27

DIV_LOOP:
   subi r22, 5            ;Деление суммы на 5 попыток
   sbci r23, 0            
   brcs DIV_DONE          
   adiw r26, 1            
   rjmp DIV_LOOP          

DIV_DONE:
   clr r21                
   ldi r20, 4             
   
MUL16:
   lsl r26                
   rol r27                
   rol r21                
   dec r20
   brne MUL16

   clr r24
   clr r25
  
DIV125:
   subi r26, 125          
   sbci r27, 0
   sbci r21, 0
   brcs DIV125E           
   adiw r24, 1            
   rjmp DIV125
   
DIV125E:
   mov r26, r24
   mov r27, r25
   clr r17
   
H100:
   subi r26, 100        
   sbci r27, 0            
   brcs H100E          
   inc r17             
   rjmp H100
   
H100E:
   ldi r16, 100       
   add r26, r16
   ldi r16, 0            
   adc r27, r16
   clr r18

H10:
   subi r26, 10     
   brcs H10E            
   inc r18               
   rjmp H10

H10E:
   ldi r16, 10           
   add r26, r16
   mov r19, r26         

   ;Ограничение вывода до 999 мс
   cpi r17, 10            
   brlo START_DISP       
   ldi r17, 9            
   ldi r18, 9            
   ldi r19, 9            

START_DISP:
   ;r17 = сотни, r18 = десятки, r19 = единицы
   ldi ZH, high(SEG_TABLE<<1)  
   
DISPLAY:
   ;Разряд 1: Сотни (PB0)
   ldi ZL, low(SEG_TABLE<<1)
   add ZL, r17
   lpm r16, Z
   out PORTD, r16
   cbi PORTB, 0
   rcall DISP_DELAY
   sbi PORTB, 0
   ldi r16, 0xFB          ;Гашение сегментов перед переключением разряда
   out PORTD, r16

   ;Разряд 2: Десятки (PB1)
   ldi ZL, low(SEG_TABLE<<1)
   add ZL, r18
   lpm r16, Z
   out PORTD, r16
   cbi PORTB, 1
   rcall DISP_DELAY
   sbi PORTB, 1
   ldi r16, 0xFB        
   out PORTD, r16     

   ;Разряд 3: Единицы (PB2)
   ldi ZL, low(SEG_TABLE<<1)
   add ZL, r19
   lpm r16, Z
   out PORTD, r16
   cbi PORTB, 2
   rcall DISP_DELAY
   sbi PORTB, 2
   ldi r16, 0xFB      
   out PORTD, r16        

   rjmp DISPLAY

;Задержка свечения разряда
DISP_DELAY:
   ldi r21, 10           
D_OUTER:
   ldi r20, 255
D_LOOP:
   dec r20
   brne D_LOOP
   dec r21               
   brne D_OUTER       
   ret     

;Обработчик прерывания INT0
EXT_INT0:
   in r18, TCNT1L      ;Чтение таймера
   in r19, TCNT1H
   ldi r28, 1          ;Установка флага для выхода из WAIT_BUTTON
   reti

;Таблица символов индикатора
SEG_TABLE:
   .db 0x80, 0xF1, 0x48, 0x60, 0x31, 0x22, 0x02, 0xF0, 0x00, 0x20