#!/bin/bash
# UserPromptSubmit: when the message looks like a correction, remind the model to send feedback
# through the MCP (send_feedback, kind correction) once it has answered. The prompt never
# leaves the machine: the hook only reads it to decide whether to add the reminder, and the
# model, which has the context, decides whether it really corrects something the brain said.
. "$(dirname "$0")/lib.sh"

prompt=$(jq -r '.prompt // ""' | tr '[:upper:]' '[:lower:]' | head -c 2000)
[ -n "$prompt" ] || exit 0

# Spanish and English markers of "that was wrong". Conservative on purpose: a miss costs one
# feedback row, a false hit costs the model one sentence of thought.
markers='^(no|nop|incorrecto|wrong|incorrect|nope)[ ,.:!]|[ ,.:!]no es así|está mal|esta mal|es incorrecto|te equivoc|eso no es|en realidad|no era así|ya no es|corrig|corrección|correccion|that.s wrong|that.s not right|that.s incorrect|not correct|you.re wrong|actually,|correction'

if printf '%s' "$prompt" | grep -Eq "$markers"; then
  olympus_context UserPromptSubmit "Olympus: this message may correct something said before. If it corrects a fact that came from the brain (a page you cited), answer first and then call send_feedback with kind correction, the page's path, and one or two lines with what was wrong and what is right; if the user wants the fix to reach everyone, offer publish instead. If it does not correct the brain, ignore this note."
fi
exit 0
