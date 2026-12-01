import Foundation

/// The rest of the sample forest: 132 more people, so the app opens on a network the size a Penn computer
/// science student really has by sophomore year (professors, classmates, a research lab, people at tech
/// firms, banks and startups, clubs, friends, home, alumni). With the 18 in `SampleData` that makes 150.
///
/// Everyone here is made up. The firms and courses are real; the people, and what they said, are not.
///
/// One person per line, fields split by `|`:
///
///     island | name | what they do | closeness | days between check-ins | days since you spoke (- = never)
///            | kind of chat | place | where you met | introduced by | leaves
///
/// Closeness is j (just met), k (know a bit), f (friendly), c (close) or m (mentor).
/// Leaves are split by `;;`, and each is `category ~ topic ~ what they told you ~ a to-do (optional)`.
enum SampleNetwork {
    /// The islands these people live on. The first five already exist in `SampleData`; the rest are new.
    /// Each island has its own few kinds of tree, so the islands look different from one another.
    static let islands: [(key: String, name: String, kind: IslandKind, trees: [TreeKind])] = [
        ("recruiting", "Recruiting", .work, [.oak, .acacia]),
        ("classes", "Classes", .school, [.oak, .pine, .cypress, .acacia]),
        ("work", "Work", .work, [.pine, .oak]),
        ("travel", "Travel", .friends, [.palm, .acacia]),
        ("clubs", "Clubs", .school, [.acacia, .willow, .palm, .oak]),
        ("prof", "Professors", .school, [.oak, .cedar, .baobab]),
        ("lab", "Research lab", .school, [.cedar, .cypress, .pine]),
        ("tech", "Big Tech", .work, [.pine, .cypress, .cedar, .oak]),
        ("fin", "Finance", .work, [.cypress, .oak, .pine]),
        ("startup", "Startups", .work, [.acacia, .palm, .willow]),
        ("friends", "Friends", .friends, [.willow, .palm, .acacia, .oak, .pine]),
        ("home", "Home", .friends, [.baobab, .oak, .willow]),
        ("alumni", "Alumni", .work, [.baobab, .cedar, .oak]),
    ]

    static let rows = """
    prof|Helen Abernathy|Professor, teaches CIS 1210 (Algorithms)|k|90|20|Office hours|Levine Hall|Met as your lecturer for CIS 1210 this fall||college~Reading group~Takes two sophomores a year into her algorithms reading group. Email her a paper you liked, not a résumé.~Email her the paper on cuckoo hashing
    prof|Marcus Feldman|Professor, teaches CIS 1200 (Programming Languages)|k|90|75|Office hours|Levine Hall|Met as your lecturer for CIS 1200 last spring||tech~OCaml~Says the students who do well in CIS 1200 write the types first and the code second.
    prof|Ananya Krishnan|Associate Professor, machine learning|f|28|12|Office hours|Amy Gutmann Hall|Met at her talk on fairness in machine learning||career~PhD or industry~Do a summer of research before deciding on a PhD. One summer tells you more than any advice.;;college~CIS 5200~Sophomores can take CIS 5200 with a permit if they have linear algebra. She signs permits in the first week only.~Ask her for a CIS 5200 permit in January
    prof|Robert Halloran|Senior Lecturer, teaches CIS 2400 (Systems)|k|90|40|Office hours|Moore Building|Met as your lecturer for CIS 2400 this fall||tech~Debugging~Use gdb before you ask. He will ask what gdb told you.
    prof|Wei-Ling Tan|Assistant Professor, human-computer interaction|f|28|33|Coffee|Levine Hall|Met at the HCI seminar||career~HCI research~Her lab runs user studies every spring and pays undergraduates to help. Applications open in December.~Apply to her spring user-study team
    prof|Dmitri Volkov|Professor, teaches MATH 2400 (Linear Algebra)|j|90|60|Office hours|David Rittenhouse Lab|Met as your lecturer for MATH 2400 this fall||college~Proofs~Write the proof in words first. Symbols come last.
    prof|Carolyn Whitfield|Academic Advisor, Penn Engineering|k|90|30|Meeting|Towne Building|Met as your advisor in first year||admin~Course plan~A CIS major with a Wharton minor fits if you take five courses in junior fall.~Send her the four-year plan draft
    prof|James Oduya|Professor, computer security|k|90|15|Office hours|Levine Hall|Met at the security club's guest lecture||tech~Capture the flag~Play picoCTF with the Penn team before taking his security course. It makes the first month easy.
    prof|Elena Vasquez|Lecturer, teaches CIS 4120 (UI/UX)|f|28|5|Office hours|Levine Hall|Met as your lecturer for CIS 4120 this fall||career~Portfolio~A case study should show what you threw away, not only the final screens.;;tech~Prototyping~Test on a real phone by week three. The simulator hides every thumb problem.
    prof|Thomas Brennan|Professor at Wharton, teaches STAT 4300|j|90|-|||Met at the statistics department open house||
    prof|Yusuf Demir|Assistant Professor, robotics, GRASP Lab|k|90|60|Meeting|Levine Hall|Met at the GRASP Lab open day||tech~Robotics~The GRASP Lab takes sophomores who can already use ROS. Do the online tutorials first.
    prof|Margaret O’Connell|Professor, teaches the first-year writing seminar|k|90|70|Office hours|Fisher-Bennett Hall|Met as your lecturer for the writing seminar last year||books~Writing~Cut the first paragraph of every draft. The essay usually starts in the second.
    classes|Aisha Rahman|Sophomore in CIS at Penn|c|14|3|Study group|Levine Hall|Met in the CIS 1210 lecture||college~Homework~Starts every homework the day it is released and does one problem a day.;;food~Lunch~The cart on 38th and Spruce gives extra rice if you ask before noon.
    classes|Lucas Ferreira|Sophomore in Computer Engineering at Penn|f|21|10|Coffee|Houston Hall|Met in the CIS 2400 lab||tech~Arduino~Has spare Arduino kits from ESE 1500 and lends them out.
    classes|Hye-jin Choi|Junior in CIS, TA for CIS 1200|k|28|18|Office hours|Levine Hall|Met as your TA last spring|Ethan Caldwell|college~Becoming a TA~TA applications open in March. They ask for your grade and one professor’s word.~Apply to be a TA for CIS 1200 in March
    classes|Noah Goldberg|Sophomore in Networked and Social Systems at Penn|f|21|25|Coffee|Saxbys|Met in the CIS 1600 recitation||college~NETS or CIS~NETS has two fewer systems courses and two more economics ones. He switched for the game theory.
    classes|Fatima Al-Sayed|Sophomore in Bioengineering at Penn|k|28|8|Study group|Van Pelt Library|Met in the MATH 2400 study group||health~Sleep~Stops working at midnight during exams, no matter what. Her grades went up.
    classes|Ethan Caldwell|Senior in CIS, head TA for CIS 1210|k|28|14|Office hours|Levine Hall|Met as head TA for CIS 1210 this fall||college~Recitation~Recitation problems come back on the midterm almost word for word.
    classes|Zara Hussain|Sophomore in CIS and Cognitive Science at Penn|f|21|6|Coffee|United By Blue|Met in the CIS 4120 project team||books~Design~Lent you ‘The Design of Everyday Things’. Wants it back by winter break.~Give back her copy of The Design of Everyday Things
    classes|Mateo Rossi|Exchange student from Milan, studies CIS|k|28|30|Lunch|Houston Hall|Met in the CIS 2400 lecture||travel~Italy~Visit Bologna over Rome if you only have three days. Better food, no queues.
    classes|Olivia Bennett|Sophomore in Mathematics at Penn|j|28|-|||Met in MATH 2400, in the next seat||
    classes|Tunde Adeyemi|Sophomore in CIS at Penn|f|21|2|Lunch|Houston Hall|Met in the CIS 1210 recitation||tech~Side project~Building a Penn course planner in Swift and wants someone to do the design.~Send him the course planner mockups
    lab|Priyanka Desai|PhD student, machine learning lab|f|21|7|Meeting|Amy Gutmann Hall|Met when you emailed the lab about research|Ananya Krishnan|tech~Reading papers~Read the abstract, the figures, then the conclusion. Only read the rest if you still care.;;career~Research~Offered a small project on data labelling for spring if you can give six hours a week.~Tell her if you can do six hours a week in spring
    lab|Gabriel Moreau|Postdoc, natural language processing group|k|28|20|Coffee|Amy Gutmann Hall|Met at the lab’s Friday reading group|Priyanka Desai|tech~PyTorch~Write the data loader first and print one batch. Most bugs are in the data.
    lab|Lin Zhao|PhD student, computer vision|k|28|45|Coffee|Levine Hall|Met at the lab’s Friday reading group|Priyanka Desai|career~Graduate school~Applied to twelve PhD programmes. Says the letter from a research supervisor mattered most.
    lab|Samuel Okonkwo|Junior, undergraduate researcher|f|21|9|Lunch|Houston Hall|Met at the lab’s Friday reading group||college~Getting into a lab~Got his place by fixing a bug in the lab’s open code and emailing the fix.
    lab|Ingrid Solberg|Lab manager, GRASP Lab|j|28|-|||Met on the GRASP Lab tour||
    lab|Rahul Iyer|PhD student, distributed systems|k|28|26|Coffee|Levine Hall|Met at a systems reading group||tech~Distributed systems~Take CIS 5050 before any internship in infrastructure. Interviewers ask straight from it.
    lab|Camille Dubois|Master’s student, data science|k|28|12|Coffee|Amy Gutmann Hall|Met at the lab’s Friday reading group||money~Research pay~Summer research at Penn pays about five thousand dollars through PURM. The deadline is in February.~Apply to PURM before February
    lab|Kofi Mensah|PhD student, human-computer interaction|f|28|60|Coffee|Levine Hall|Met at the HCI seminar|Wei-Ling Tan|tech~User studies~Five users find most of the problems. Run five, fix, then run five more.
    tech|Jessica Wong|Software Engineer at Google, New York|k|28|14|Call||Met through Leo P.|Leo Park|career~Google interviews~Google asks interns two coding rounds. Practise in a shared document with no autocomplete.
    tech|Andre Williams|Software Engineer at Microsoft, Redmond|k|28|22|Call||Met at the Microsoft information session|Rachel Kim|career~Explore programme~Microsoft Explore is for first and second years only. Applications close in early January.~Apply to Microsoft Explore
    tech|Sneha Kapoor|Product Manager at Google, Mountain View|k|28|35|Call||Met at a product management panel||career~Product roles~The associate product manager programme hires seniors. As a sophomore, do one engineering internship first.
    tech|Brian O’Malley|Engineering Manager at Amazon, Seattle|j|28|20|Call||Met at the fall career fair||career~Amazon~Amazon’s intern interview is one online test and one call. Know the leadership principles by name.
    tech|Yuki Tanaka|iOS Engineer at Apple, Cupertino|f|28|9|Call||Met at a Swift meetup in Philadelphia||tech~SwiftUI~Apple interviewers like to see an app you shipped. Even a small one on TestFlight counts.;;tech~Accessibility~Turn on VoiceOver and use your own app for five minutes. You will find three bugs.~Use the app with VoiceOver for five minutes
    tech|Carlos Mendoza|Software Engineer at Meta, Menlo Park|k|28|17|Call||Met through Grace L.|Grace Liu|career~Meta University~Meta University takes sophomores for ten weeks. They care about projects more than grades.
    tech|Greta Schmidt|Site Reliability Engineer at Google, Zurich|j|28|-|||Met at a Google tech talk in Levine Hall||
    tech|Kevin Nguyen|Software Engineer at Netflix, Los Gatos|k|90|50|Call||Met at a Penn alumni panel||career~Netflix~Netflix hires almost no interns. Get two years somewhere else, then apply.
    tech|Amara Nwosu|Data Scientist at Spotify, New York|f|28|11|Coffee|Blue Bottle, Bryant Park|Met at a data science meetup in New York||tech~Data interviews~SQL is asked in every data interview. Learn window functions.;;life~New York~Lives in Astoria. Says the commute is worth the rent.
    tech|Oscar Lindqvist|Software Engineer at Stripe, Dublin|k|28|30|Call||Met through Daniel O.|Daniel Okafor|tech~Payments~Stripe’s interview has a bug-fixing round in a real codebase. Practise reading other people’s code.
    tech|Rachel Kim|University Recruiter at Microsoft|j|28|25|Coffee|Engineering career day|Met at the Engineering career day||career~Following up~Follow up within two days of a career fair, and name the thing you talked about.
    tech|Vikram Shah|Machine Learning Engineer at NVIDIA|k|28|19|Call||Met at the NVIDIA campus talk||tech~GPUs~Learn the basics of CUDA from NVIDIA’s free course. Few people at your level will have.
    tech|Sophie Laurent|Designer at Airbnb, San Francisco|k|28|58|Call||Met at a design conference online||career~Design engineering~Design engineer roles want someone who can prototype in code. Your SwiftUI work fits.
    tech|Tyler Jackson|Software Engineer at Salesforce|j|28|12|Call||Met at the fall career fair||career~Return offers~Most of his intern class got return offers. The ones who did not never asked for feedback.
    tech|Mei Chen|Software Engineer at LinkedIn, Sunnyvale|f|28|4|Call||Met through Priya R.|Priya Raman|career~Referrals~Offered to refer you for the summer internship once the posting opens.~Send her your résumé when the LinkedIn posting opens
    tech|Ibrahim Yusuf|Cloud Engineer at Amazon Web Services|k|28|27|Call||Met at an AWS student workshop||tech~AWS~Get the Cloud Practitioner certificate over winter break. It is two weekends of study.
    tech|Marisol Vega|Software Engineer at Airbnb, San Francisco|k|28|16|Call||Met through Yuki T.|Yuki Tanaka|career~Team matching~Airbnb matches interns to teams after the offer. Say which team you want in the first call.
    tech|Laura Bianchi|Research Scientist at Google DeepMind, London|j|90|70|Call||Met after her guest lecture in CIS 5200||tech~Research careers~Research scientist roles need a PhD. Research engineer roles do not.
    fin|Alexander Novak|Quantitative Trader at Jane Street|k|28|16|Call||Met at the Jane Street game night||career~Trading interviews~Jane Street asks probability and betting games. Practise expected value in your head.
    fin|Charlotte Hayes|Software Engineer at Citadel Securities|k|28|24|Call||Met at the Citadel information session||tech~C++~Low-latency teams want C++. Take CIS 1901 in the spring.~Sign up for CIS 1901
    fin|Rohan Gupta|Quantitative Researcher at Two Sigma|j|28|31|Call||Met at a quant finance panel||career~Quant research~Take statistics and one machine learning course before applying. They test both.
    fin|Emily Thornton|Investment Banking Analyst at Goldman Sachs|f|28|13|Coffee|Joe Coffee|Met through Sofia M.|Sofia Marín|career~Banking or tech~Works ninety hours a week. Says to choose banking only if you want the job, not the exit.;;wellbeing~Burnout~Keeps Saturday mornings for running. It is the one thing she does not cancel.
    fin|Darius Rahimi|Software Engineer at Bloomberg, New York|k|28|8|Call||Met at the Bloomberg campus visit||career~Bloomberg~Bloomberg interviews sophomores and pays for the trip to New York.
    fin|Isabel Navarro|Technology Analyst at Morgan Stanley|k|28|37|Call||Met at the Wharton finance fair||career~Bank technology~Bank technology programmes recruit a year early. Sophomore summer is when they hire.
    fin|William Ashworth|Portfolio Manager at Vanguard, Malvern|m|90|45|Lunch|White Dog Cafe|Family friend||money~Investing~Put the first savings into an index fund and do not look at it for ten years.;;career~Résumé~Offered to read your résumé before recruiting starts in August.~Send him the résumé draft
    fin|Tiffany Zhou|Quantitative Developer at Hudson River Trading|j|28|-|||Met at the HRT puzzle night||
    fin|Jamal Robinson|Software Engineer at Capital One|k|28|21|Call||Met at the fall career fair||career~Capital One~Capital One’s summit for sophomores is in March. It leads straight to intern offers.
    fin|Katarina Horvat|Trader at Susquehanna, Bala Cynwyd|k|28|10|Coffee|Elixr Coffee|Met at the Susquehanna poker night||career~Susquehanna~Susquehanna is fifteen minutes from campus and teaches poker to new traders. They like people who play games.
    fin|Nathan Fischer|Analyst at JPMorgan|j|28|62|Call||Met at the Wharton finance fair||career~Networking~Send three short emails a week during recruiting season. Most replies come from the third.
    fin|Aditi Rao|Data Engineer at BlackRock|k|28|15|Call||Met at a women in finance panel||tech~Python~BlackRock’s Aladdin team hires Python developers out of Penn every year.
    fin|Christopher Lang|Vice President of Engineering at Goldman Sachs|j|90|40|Call||Met at a Penn alumni panel||career~Interviews~Read the team’s public engineering blog before any interview. Almost nobody does.
    fin|Lena Hoffmann|Product Manager at Plaid|k|28|20|Call||Met at a fintech meetup||career~Fintech~Fintech startups hire fewer interns but give them real work. Apply in the autumn.
    startup|Zoe Martinez|Co-founder of Tally, Y Combinator|f|28|6|Coffee|Elixr Coffee|Met at a Venture Lab pitch night||career~Founding~Started with a tool for her own club’s budget. Says to build for a problem you already have.;;money~Fundraising~Raised a small round from Penn alumni first. Warm introductions closed in days.
    startup|Raj Malhotra|Founding Engineer at Ramp|k|28|18|Call||Met through Zoe M.|Zoe Martinez|career~Early startups~At a small company you choose your manager, not the brand. Ask who you would report to.
    startup|Clara Jensen|Partner at First Round Capital, Philadelphia|j|90|30|Coffee|La Colombe|Met through Zoe M.|Zoe Martinez|career~Dorm Room Fund~Dorm Room Fund takes student partners each spring. Sophomores get in.~Apply to Dorm Room Fund in spring
    startup|Malik Thompson|Founder of Stride, a fitness app|f|28|11|Coffee|Pennovation Works|Met at a Venture Lab pitch night||tech~Shipping~Shipped his first version in three weeks with ugly screens. Users cared about speed.
    startup|Yara Khalil|Product Designer at Figma|k|28|23|Call||Met at a Figma campus workshop||tech~Design systems~Name components by what they do, not how they look.
    startup|Peter Novotny|Engineer at OpenAI|j|28|35|Call||Met at a machine learning meetup||tech~AI work~Says the people who do well there read the research and also ship code.
    startup|Simone Baptiste|Head of Growth at Duolingo, Pittsburgh|k|28|9|Call||Met at a product management panel||languages~Streaks~The streak is Duolingo’s most tested feature. Small daily habits beat long sessions.
    startup|Hugo Lambert|Co-founder of Parcel, a Penn startup|f|14|4|Coffee|Pennovation Works|Met at a hackathon|Chloe Zhang|career~Joining a startup~Needs an iOS developer for ten hours a week and can pay from the spring.~Tell Hugo yes or no on the iOS work
    startup|Anjali Verma|Engineer at Anthropic|j|28|-|||Met at an AI safety reading group||
    startup|Diego Fuentes|Founder in residence at Venture Lab|k|28|26|Coffee|Tangen Hall|Met at Venture Lab office hours||career~Venture Lab~Venture Lab gives free desk space and a small grant to student teams.
    startup|Freya Andersson|Engineer at Notion, New York|k|28|54|Call||Met at a Penn alumni panel||tech~Writing~Engineers who write clear documents get promoted faster.
    startup|Jordan Ellis|Angel investor, Penn class of 2012|m|90|20|Call||Met through Clara J.|Clara Jensen|money~Equity~Ask what percentage of the company your options are, not how many there are.
    recruiting|Patricia Gomez|Career Advisor at Penn Career Services|k|28|10|Meeting|McNeil Building|Met through Career Services||career~Résumé~One page, no summary line, projects above coursework.
    recruiting|Hassan Farouk|University Recruiter at Google|j|28|20|Call||Met at the fall career fair||career~Timeline~Google intern postings open in late August and close when full, not on a date.
    recruiting|Michelle Tran|Recruiter at Two Sigma|j|28|-|||Met at the Engineering career day||
    recruiting|Owen Fitzgerald|Senior in CIS, interned at Meta|f|21|13|Coffee|Saxbys|Met through Priya R.|Priya Raman|career~Mock interviews~Offered to run a mock interview before your first round.~Book a mock interview with Owen
    clubs|Naomi Fraser|Design lead at Penn Labs|f|21|5|Meeting|Levine Hall|Met at a Penn Labs design review|Arjun Mehta|tech~Design reviews~Bring two options to a design review, never one.
    clubs|Isaac Rosen|Co-director of Hack4Impact|k|28|16|Coffee|Houston Hall|Met at the activities fair||career~Nonprofit projects~Hack4Impact builds for Philadelphia nonprofits. Applications open in the first week of term.
    clubs|Leila Nasser|President of Women in Computer Science|k|28|20|Coffee|Levine Hall|Met at a joint club social||relationships~Mentoring~The club pairs sophomores with seniors each semester. Anyone can sign up to mentor first-years.
    clubs|Connor Walsh|Captain of Penn Club Climbing|f|14|8|Climbing|Pottruck Gym|Met at beginners’ night||health~Climbing~Beginners’ night is Tuesday at Pottruck. Shoes are free to borrow.
    clubs|Sakura Ito|Editor at The Daily Pennsylvanian|k|28|44|Coffee|Houston Hall|Met at the activities fair||books~Student paper~The paper’s web team needs developers and gives you real traffic to work with.
    clubs|Emeka Obi|Treasurer of Penn Blockchain|j|28|20|Meeting|Huntsman Hall|Met at the activities fair||money~Crypto~Says to treat it as a class project, not an investment.
    clubs|Julia Kowalski|Organiser at PennApps|f|21|3|Meeting|Levine Hall|Met through Chloe Z.|Chloe Zhang|tech~Hackathons~PennApps needs volunteers for check-in. Volunteers get first pick of workshops.~Sign up to volunteer at PennApps
    clubs|Aaron Levy|Lead of Penn Aerial Robotics|k|28|25|Meeting|Towne Building|Met at the activities fair||tech~Drones~The team needs someone to write the ground-station app.
    clubs|Bianca Santos|Director of Penn Dance|k|28|12|Coffee|Saxbys|Met through a hallmate||wellbeing~Balance~Keeps one activity that has nothing to do with her major. Says it is why she is not worn out.
    clubs|Rishi Agarwal|Head of the Penn Data Science Group|j|28|-|||Met at the activities fair||
    clubs|Tessa Morgan|Coach of Penn Club Running|k|28|61|Run|The Palestra|Met at a Sunday long run||health~Running~Long runs are Sunday at 9 from the Palestra. All paces.
    friends|Jack Sullivan|Roommate, Sophomore in Mechanical Engineering|c|14|1|Dinner|Hill House|Met as roommates in first year||life~Housing~Wants to sign the lease on the 41st Street house by December.~Decide on the 41st Street lease;;food~Cooking~Makes a good chilli. Promised the recipe.
    friends|Amelia Clarke|Sophomore in Nursing at Penn|c|14|6|Coffee|Saxbys|Met in the first-year hall||health~Flu shots~Free flu shots at Student Health until the end of term.
    friends|Min-jun Kang|Sophomore at Wharton|c|14|4|Dinner|Han Dynasty|Met in the first-year hall||money~Budgeting~Tracks every dollar in a spreadsheet. Offered to share the template.
    friends|Layla Mansour|Sophomore in Architecture at Penn|f|14|18|Coffee|Meyerson Hall|Met at orientation||life~Studio~Lives in the studio during reviews. Bring her coffee, not questions.
    friends|Theo Papadopoulos|Sophomore in Economics at Penn|f|14|9|Lunch|Houston Hall|Met in the first-year hall||food~Baklava~His mother sends baklava every month. He shares if you ask early.
    friends|Imani Jefferson|Sophomore in Political Science at Penn|c|14|2|Coffee|Saxbys|Met at orientation||relationships~Birthday~Her birthday is 14 December. She wants a quiet dinner, not a party.~Book dinner for Imani’s birthday
    friends|Felix Bauer|Junior in Physics at Penn|f|14|30|Coffee|Van Pelt Library|Met in a physics study group||books~Science fiction~Recommends ‘The Three-Body Problem’ and wants to talk about it after.
    friends|Chiara Romano|Sophomore in Fine Arts at Penn|f|14|11|Coffee|United By Blue|Met through Layla M.|Layla Mansour|life~Exhibition~Her prints are in the student show at Addams Hall until the end of term.~See Chiara’s prints at Addams Hall
    friends|David Osei|Sophomore in CIS at Penn, hallmate|c|14|5|Dinner|Hill House|Met in the first-year hall||tech~Game jam~Wants to enter the winter game jam as a team of two.
    friends|Nadia Karimi|Sophomore in Biology at Penn|f|14|13|Study group|Fisher Fine Arts Library|Met in the first-year hall||health~Studying~Studies in Fisher Fine Arts every evening. Says it is the quietest library.
    friends|Ryan O’Brien|Sophomore in Finance at Wharton|f|14|21|Lunch|Huntsman Hall|Met through Min-jun K.|Min-jun Kang|money~Paper trading~Runs a paper-trading league with friends. The prize is bragging rights.
    friends|Hana Kobayashi|Sophomore in Linguistics at Penn|f|14|7|Coffee|Saxbys|Met in a Japanese class||languages~Japanese~Offered to practise Japanese over lunch once a week.~Set a weekly Japanese lunch with Hana
    friends|Sebastian Cruz|Sophomore in Music at Penn|k|14|10|Coffee|Houston Hall|Met through Chiara R.|Chiara Romano|life~Concert~Plays cello in the Penn Symphony. The winter concert is on 6 December.
    friends|Tara Singh|Junior in CIS, your first-year RA|f|28|15|Coffee|Saxbys|Met as your RA in first year||life~Sophomore year~Says sophomore year is when to try the thing you are scared of.
    friends|Luke Anderson|Sophomore in Chemistry at Penn|k|14|-|||Met at a hall barbecue||
    friends|Esther Cohen|Sophomore in Philosophy at Penn|f|14|3|Walk|Schuylkill River Trail|Met in the writing seminar||wellbeing~Walks~Walks the Schuylkill trail every Sunday morning and likes company.
    home|Mum|Family, back home|c|14|3|Call||Family||life~Flights~Wants your flight home as soon as it is booked.~Send Mum the flight details;;food~Dumplings~Her dumpling recipe: more ginger than you think.
    home|Dad|Family, back home|c|14|10|Call||Family||money~Receipts~Keep every receipt for textbooks. He will sort out the tax form in April.
    home|Nan|Family, back home|c|28|24|Call||Family||life~Postcards~Likes a postcard more than a call. Send one from Philadelphia.~Post Nan a card from Philadelphia
    home|Chris Walker|Best friend from high school, studies at Michigan|c|14|12|Call||Met in year seven||life~Winter break~Home from 18 December. Wants the old Friday basketball game back.
    home|Jenny Lim|High school friend, studies at NYU|f|28|19|Call||Met in high school||travel~New York~Has a couch in the East Village any weekend you want to visit.
    home|Mr Harrison|High school computer science teacher|m|90|95|Call||Met in his programming class at school||career~Speaking~Asked you to speak to his class about studying computer science at Penn.~Reply to Mr Harrison about speaking to his class
    home|Sarah Mitchell|High school friend, on a gap year in Berlin|f|28|20|Call||Met in high school||travel~Berlin~Says to come in spring. In winter it is dark by four.
    home|Alex Whitlock|Cousin, software engineer in Toronto|f|28|14|Call||Family||career~First job~Took the smaller company and learned more in a year than friends at big ones.
    work|Stephanie Russo|Product Manager at Comcast|k|28|20|Call||Met on your summer internship|Hannah Lee|career~Product~Asks every intern to write one page on what they shipped. Keep yours.
    work|Deepak Nair|Senior Engineer at Comcast|f|28|12|Call||Met on your summer internship|Ravi Menon|tech~Testing~Write the test that fails first. He will not review code without one.
    work|Monica Alvarez|HR Partner at Comcast|j|28|48|Call||Met on your summer internship||admin~Return offers~Return-offer letters go out in September. Check the Comcast email, not Penn’s.
    work|Trevor Hughes|Fellow intern, junior at Drexel|f|21|15|Lunch|Reading Terminal Market|Met on your summer internship||food~Lunch~Reading Terminal on Fridays. Get there before noon.
    work|Angela Wu|Director of Engineering at Comcast|j|90|80|Meeting|Comcast Technology Center|Met on your summer internship|Hannah Lee|career~Meetings~Says the interns she remembers asked one good question in every meeting.
    alumni|Rebecca Stein|Penn class of 2015, Engineering Director at Dropbox|m|90|30|Call||Met through the Penn alumni mentoring programme||career~Mentoring~Happy to talk once a term. Wants a short update first so the call is useful.~Send Rebecca a term update
    alumni|Michael Adebayo|Penn class of 2019, Senior Engineer at Uber|k|28|22|Call||Met at a Penn alumni panel||career~First two years~Change teams once in the first two years. You learn what good looks like.
    alumni|Joanna Seo|Penn class of 2020, Product Manager at Shopify|k|28|22|Call||Met at a Penn alumni panel||career~Engineer to product~Moved to product after two years of engineering. Says those years made her credible.
    alumni|Victor Hernandez|Penn class of 2010, CTO of a health startup|m|90|100|Call||Met at the Penn alumni mixer in New York||health~Health software~Health software moves slowly but the problems are real. He hires Penn interns each summer.
    alumni|Alison Burke|Penn class of 2017, Staff Designer at Apple|k|90|25|Call||Met through Rebecca S.|Rebecca Stein|career~Design at Apple~Apple’s design teams hire through referrals. Keep the portfolio short.
    alumni|Samir Qureshi|Penn class of 2021, Software Engineer at Databricks|f|28|8|Coffee|Joe Coffee|Met at a Penn alumni panel||tech~Data engineering~Learn the basics of Spark. Every data team uses it or something like it.
    alumni|Caroline Dupont|Penn class of 2014, Venture Partner|j|90|-|||Met at the Penn alumni mixer in New York||
    alumni|Eric Lindgren|Penn class of 2018, Engineer at SpaceX|k|90|60|Call||Met at a Penn Engineering alumni talk||career~Hardware~SpaceX interns work long hours and ship to real rockets. Apply a year ahead.
    alumni|Nia Campbell|Penn class of 2016, Engineering Manager at Etsy|f|28|17|Call||Met through Rebecca S.|Rebecca Stein|relationships~Managing up~Tell your manager what you want to learn in week one. Most interns never say.
    alumni|Paul Schneider|Penn class of 2008, Professor at Carnegie Mellon|k|90|80|Call||Met at a Penn Engineering alumni talk||college~Master’s~Carnegie Mellon’s master’s takes Penn students with research experience. Write to him in junior year.
    travel|Marta Kowalczyk|Exchange student from Warsaw|f|14|10|Coffee|Saxbys|Met at the exchange students’ welcome||travel~Poland~Kraków over Warsaw for a first visit. Go in May.
    travel|Liam Doherty|Student at Trinity College Dublin|k|28|40|Call||Met in a hostel in Lisbon||travel~Dublin~Has a spare room in Dublin over the summer.
    travel|Akira Mori|Advisor at Penn Abroad|k|90|35|Meeting|Penn Abroad office|Met through Penn Abroad||admin~Study abroad~The deadline for a spring exchange is 1 October. Credits transfer if the syllabus is approved first.
    travel|Valentina Greco|Friend from the Rome summer programme|f|28|21|Call||Met on the Rome summer programme||food~Rome~Sends her list of where to eat near Trastevere to anyone who asks.~Ask Valentina for her Trastevere list
    """
}
