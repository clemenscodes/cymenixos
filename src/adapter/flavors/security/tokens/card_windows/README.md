# Card windows

`windows.sh` is the part that every program that signs with a card shares: which machine asks for which card, and
what happens when one is plugged in, pulled out, touched or not. `gpg-signature` and
`yubikey_image_signature` read it in front of their own text.

- A machine with a card of the key asks for the PIN of that card. No other machine asks for it.
- A card that is plugged in nowhere is awaited at every machine without a card of the key. The PIN typed there waits
  in memory until that card is plugged in there.
- Where a machine has several cards of the key, it asks for one of them, and its window names that card. None of them
  is awaited elsewhere.
- An agent whose window belongs to another program is asked again after the time that agent waits.
- A card that another program took after its PIN was typed is asked again without a second window for the PIN.
- The first signature ends the program and closes every other window.

The program that reads it states `program_name`, `pin_title`, `purpose_text`, `touch_text`, `key_serials` and
`machine_names`, and the functions `card_title`, `read_card`, `ask_window`, `start_signer`, `judge_signer`,
`report_signer` and `deliver_signature`. `judge_signer` sets `signer_outcome` to `signed`, `untouched`, `wrong_pin`,
`hidden` or `failed`. `read_card` states the card to ask in `card_serials` and every card of the key in the machine in
`plugged_serials`. It calls `prepare_race` before it writes a file and `race_windows` as its last step.
