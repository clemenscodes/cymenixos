# Token login

`token-login <module> <serial>` reads a PIN from the descriptor 3 and logs in to the card with that serial once. It ends
with 0 for the right PIN, 3 for a wrong one, 4 for a locked one, 6 where the module lists no such card and 1
where the card or the module does not answer. Only the login itself costs a try. After a wrong PIN it prints `final` where one try is left.
