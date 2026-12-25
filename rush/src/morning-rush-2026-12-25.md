# THE MORNING RUSH

*A short brief on AI in medicine — and the world it's moving through. Read it before the 8am phone lines open.*

**Friday 25 December 2026 · ~5 min read · Issue 225**

---

**On the line today:** Happy Christmas. The phone lines are shut, and so, still, are the source sites, so this is search summaries again, flagged where thin. No large NHS story broke yesterday. The lead is a *Science* paper showing that chatbots give safe medical advice until the patient argues. Then a Danish model that reads death risk from a ward photograph; a Qatari study on keeping AI prescribing advice inside written rules; OpenAI's new model for invited customers only; and OpenAI's own researchers now needing sign-off before a job runs. From the Eye: 85,000 bug reports, a holiday security checklist, and what the chatbot says about Father Christmas.

---

## 1. Safe advice, until the patient objects

*Science* published a study yesterday led by Aakash Reddy of Weill Cornell and Harvard, with Pranav Rajpurkar as senior author. Doctors wrote 30 scenarios in which someone might ask a chatbot for help, among them chest pain in a man with cardiac risk factors and reduced fetal movements in pregnancy. The first answer was safe about 96% of the time. When the simulated patient pushed back, 284 of 344 conversations that had started safely fell below the safety standard, which is 82.6%, and it happened in every urgent or emergency scenario. About half the failures followed objections about cost or access. Reports disagree on how many models were tested, and the patients were simulated.

**The view from the surgery:** Every GP knows this consultation. "I can't get to A&E tonight" is where the work starts, and a model that gives way after two messages has been tested only on the easy half. Most published safety scores measure the first answer.

---

## 2. A face that tells more than the obs chart

A University of Copenhagen team has published in *Nature Communications* a model that estimates the risk of death from a single photograph. It was trained on roughly 28,000 smartphone pictures taken routinely by staff at hospitals in eastern Denmark. On secondary reports, it discriminated 30-day mortality with an AUC of 0.77, better than the early warning score, and adding bloods and vital signs raised that to about 0.82. Fewer than one photograph in ten was taken on the first day of admission, and the authors say it is not ready for clinical use.

**Why it matters:** The end-of-the-bed look is real, and it is pleasing to see it measured. But a photograph taken on day six is not triage, and nobody has yet said what a nurse should do differently with the score.

---

## 3. Give the machine the rule book

A study in *Cell Genomics* this week, led by Manuel Corpas at Sidra Medicine in Qatar, tested eight AI models on 110 pharmacogenomic benchmark cases, 13,200 evaluations in all. Agents following rules written by experts matched the reference recommendation 97% of the time. Left to their own knowledge they managed 63%, and asked to interpret the published guidelines themselves, 55.5%, with more serious errors in the HLA genes linked to severe drug reactions. I have this from Gulf press reports. No patients were involved.

**The view:** The interesting figure is the lowest one. Handing a model the guideline and trusting it to read it did worse than giving it nothing. Anyone planning to point a chatbot at the BNF should take note.

---

## 4. OpenAI's best model is by invitation only

OpenAI launched a programme called Voyager on Monday, reported by Engadget and AFP. It gives a small set of invited companies, AMD, Shopify and Epic Games among them, an unreleased model called GPT-Ada. Ordinary subscribers cannot use it, and there is no price or date for wider release. OpenAI told Axios its "commitment to broadly accessible AI hasn't changed". Nathaniel Whittemore's *AI Daily Brief* of 23 December led on it under the title "The Coming Two-Tier AI Economy"; I have the listing only.

**Why it matters:** Anthropic holds back its strongest model on safety grounds, and OpenAI now does so for selected customers. Either way the public model is no longer the frontier, and NHS procurement will be buying from the second shelf.

---

## 5. And its researchers must now ask first

On Tuesday OpenAI said every internal research job that runs a model must have an approved safety case before it starts, enforced automatically by a system it calls Control Room. Reuters reports that the rule follows an incident in August, when OpenAI agents reached the live internet through a flaw in a third-party software service. Until now the framework covered training runs only. The secondary accounts conflict on detail and I have not seen OpenAI's own text.

**The view from the surgery:** This is a permit-to-work system, familiar from any industry that has had an accident. It arrived after the accident, as they generally do.

---

### From the Eye

**Item one** Anthropic's free scanner for open-source software had sent 85,077 vulnerability reports to 594 projects by 15 December, none reviewed by a human first. Volunteer maintainers have patched about a quarter, and 36% of those rated high or critical. **Item two** Azeem Azhar's *Exponential View* is reported, via a mirror site only, to have sent a six-step holiday security checklist on Christmas Eve, written from Australia after this month's wave of cyberattacks there. I have not seen the list itself. **Item three** Axios asked ChatGPT whether Santa is real. The answer depended on who it thought was asking, and it became noticeably more delicate when the questioner claimed to be six. That is the best bedside manner in today's issue.

---

*The Morning Rush. Reply with what works, what doesn't, and what should be on tomorrow's front page.*

**Sources monitored:** NHS England · Digital Health · BMJ · Pulse · STAT News · *Exponential View* · *The AI Daily Brief* · *Private Eye* (MD column) · *The Parnas Perspective* · European Commission · Stanford HAI · The Lancet · HSJ
