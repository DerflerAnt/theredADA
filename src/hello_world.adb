with Ada.Text_IO; use Ada.Text_IO;
with Ada.Integer_Text_IO; use Ada.Integer_Text_IO;
with Ada.Float_Text_IO;

procedure Hello_World is

   -- Захищений об'єкт для синхронізації виводу
   protected Console_Lock is
      procedure Log (Msg : String);
   end Console_Lock;

   protected body Console_Lock is
      procedure Log (Msg : String) is
      begin
         Put_Line (Msg);
      end Log;
   end Console_Lock;

   -- Тип задачі-суматора
   task type Summator is
      entry Init (ID_Val : Integer; Step_Val : Long_Long_Integer);
      entry Start;
      entry Stop;
   end Summator;

   type Summator_Ptr is access all Summator;

   task body Summator is
      ID      : Integer;
      Sum     : Long_Long_Integer := 0;
      Count   : Long_Long_Integer := 0;
      Step    : Long_Long_Integer;
      Running : Boolean := True;
   begin
      accept Init (ID_Val : Integer; Step_Val : Long_Long_Integer) do
         ID   := ID_Val;
         Step := Step_Val;
      end Init;

      accept Start;

      while Running loop
         select
            accept Stop do
               Running := False;
            end Stop;
         else
            -- Логіка: додаємо крок до суми
            Sum   := Sum + Step;
            Count := Count + 1;
         end select;
      end loop;

      -- Вивід результатів (розбито на частини для дотримання довжини рядка)
      Console_Lock.Log 
        ("[Task" & Integer'Image (ID) & "] Sum:" &
         Long_Long_Integer'Image (Sum) & " | Step:" &
         Long_Long_Integer'Image (Step) & " | Count:" &
         Long_Long_Integer'Image (Count));
   end Summator;

   -- Задача для контролю часу
   task type Control_Timer is
      entry Set_Timer (W_Ptr : Summator_Ptr; Secs : Float);
   end Control_Timer;

   task body Control_Timer is
      W : Summator_Ptr;
      S : Float;
   begin
      accept Set_Timer (W_Ptr : Summator_Ptr; Secs : Float) do
         W := W_Ptr;
         S := Secs;
      end Set_Timer;

      delay Duration (S);
      W.Stop;
   end Control_Timer;

   type Timer_Ptr is access all Control_Timer;

   Temp_Float : Float;
   User_Step  : Integer;
   Task_ID    : Integer := 1;
   Dummy_Char : Character;
   EOL        : Boolean;

begin
   Put ("Enter sequence step (integer > 0): ");
   Get (User_Step);
   Skip_Line;

   Put_Line ("Enter work times in seconds (separated by space):");

   while not End_Of_Line loop
      Ada.Float_Text_IO.Get (Temp_Float);

      declare
         S : constant Summator_Ptr := new Summator;
         T : constant Timer_Ptr    := new Control_Timer;
      begin
         S.Init (Task_ID, Long_Long_Integer (User_Step));
         S.Start;
         T.Set_Timer (S, Temp_Float);
      end;

      Task_ID := Task_ID + 1;

      -- Пропуск пробілів між числами
      loop
         Look_Ahead (Dummy_Char, EOL);
         exit when EOL or else Dummy_Char /= ' ';
         Get (Dummy_Char);
      end loop;
   end loop;

   Put_Line ("--- All tasks started ---");
end Hello_World;