create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  name text not null,
  role text not null check (role in ('child', 'guardian')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.child_guardian_links (
  guardian_id uuid not null references public.profiles(id) on delete cascade,
  child_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (guardian_id, child_id),
  check (guardian_id <> child_id)
);

create table if not exists public.child_profiles (
  account_id uuid primary key references public.profiles(id) on delete cascade,
  name text not null,
  avatar text not null default 'smile',
  details text not null default '',
  grade int not null check (grade between 1 and 10),
  focus text not null default 'mixed',
  difficulty text not null default 'easy',
  daily_goal int not null default 5,
  updated_at timestamptz not null default now()
);

create table if not exists public.learning_progress (
  account_id uuid primary key references public.profiles(id) on delete cascade,
  streak int not null default 0,
  longest_streak int not null default 0,
  stars int not null default 0,
  points int not null default 0,
  words_learned int not null default 0,
  daily_completed int not null default 0,
  last_challenge_date date,
  completed_dates text[] not null default '{}',
  achievements text[] not null default '{}',
  difficult_words text[] not null default '{}',
  updated_at timestamptz not null default now()
);

create table if not exists public.practice_results (
  id uuid primary key default gen_random_uuid(),
  account_id uuid not null references public.profiles(id) on delete cascade,
  word text not null,
  answer text not null,
  correct boolean not null,
  grade int not null check (grade between 1 and 10),
  duration_seconds int not null default 0 check (duration_seconds >= 0),
  completed_at timestamptz not null default now()
);

create table if not exists public.daily_challenge_status (
  account_id uuid primary key references public.profiles(id) on delete cascade,
  date date not null,
  word text not null,
  completed boolean not null default false,
  points int not null default 0,
  streak int not null default 0,
  updated_at timestamptz not null default now()
);

create table if not exists public.rewards (
  account_id uuid not null references public.profiles(id) on delete cascade,
  reward_id text not null,
  unlocked boolean not null default false,
  claimed boolean not null default false,
  updated_at timestamptz not null default now(),
  primary key (account_id, reward_id)
);

create table if not exists public.notification_preferences (
  account_id uuid primary key references public.profiles(id) on delete cascade,
  daily_practice boolean not null default true,
  unfinished_challenge boolean not null default true,
  streak boolean not null default true,
  achievement boolean not null default true,
  updated_at timestamptz not null default now()
);

create table if not exists public.competition_entries (
  date date not null,
  grade int not null check (grade between 1 and 10),
  account_id uuid not null references public.profiles(id) on delete cascade,
  display_name text not null,
  avatar text not null default 'smile',
  verified_points int not null check (verified_points between 0 and 50),
  completed_at timestamptz not null default now(),
  primary key (date, grade, account_id)
);

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  insert into public.profiles (id, email, name, role)
  values (
    new.id,
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data->>'name', 'Learner'),
    coalesce(new.raw_user_meta_data->>'role', 'child')
  )
  on conflict (id) do update
    set email = excluded.email,
        name = excluded.name,
        role = excluded.role;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert or update on auth.users
for each row execute procedure public.handle_new_user();

create or replace function public.is_linked_guardian(target uuid)
returns boolean
language sql
stable
security invoker
as $$
  select exists (
    select 1
    from public.child_guardian_links
    where guardian_id = auth.uid()
      and child_id = target
  );
$$;

alter table public.profiles enable row level security;
alter table public.child_guardian_links enable row level security;
alter table public.child_profiles enable row level security;
alter table public.learning_progress enable row level security;
alter table public.practice_results enable row level security;
alter table public.daily_challenge_status enable row level security;
alter table public.rewards enable row level security;
alter table public.notification_preferences enable row level security;
alter table public.competition_entries enable row level security;

create policy profiles_own_select on public.profiles for select
using (id = auth.uid() or public.is_linked_guardian(id));
create policy profiles_own_update on public.profiles for update
using (id = auth.uid())
with check (
  id = auth.uid()
  and role = (select role from public.profiles where id = auth.uid())
);

create policy links_guardian_select on public.child_guardian_links for select
using (guardian_id = auth.uid() or child_id = auth.uid());

create policy child_profiles_own_or_guardian_select on public.child_profiles for select
using (account_id = auth.uid() or public.is_linked_guardian(account_id));
create policy child_profiles_own_or_guardian_update on public.child_profiles for update
using (account_id = auth.uid() or public.is_linked_guardian(account_id))
with check (account_id = auth.uid() or public.is_linked_guardian(account_id));
create policy child_profiles_own_or_guardian_insert on public.child_profiles for insert
with check (account_id = auth.uid() or public.is_linked_guardian(account_id));

create policy progress_own_or_guardian_select on public.learning_progress for select
using (account_id = auth.uid() or public.is_linked_guardian(account_id));
create policy progress_child_write on public.learning_progress for all
using (account_id = auth.uid())
with check (account_id = auth.uid());

create policy results_own_or_guardian_select on public.practice_results for select
using (account_id = auth.uid() or public.is_linked_guardian(account_id));
create policy results_child_insert on public.practice_results for insert
with check (account_id = auth.uid());

create policy challenge_own_or_guardian_select on public.daily_challenge_status for select
using (account_id = auth.uid() or public.is_linked_guardian(account_id));
create policy challenge_child_insert on public.daily_challenge_status for insert
with check (account_id = auth.uid());
create policy challenge_child_update on public.daily_challenge_status for update
using (account_id = auth.uid())
with check (account_id = auth.uid());

create policy rewards_own_or_guardian_select on public.rewards for select
using (account_id = auth.uid() or public.is_linked_guardian(account_id));
create policy rewards_child_write on public.rewards for all
using (account_id = auth.uid())
with check (account_id = auth.uid());

create policy notification_own_or_guardian_select on public.notification_preferences for select
using (account_id = auth.uid() or public.is_linked_guardian(account_id));
create policy notification_guardian_update on public.notification_preferences for all
using (public.is_linked_guardian(account_id))
with check (public.is_linked_guardian(account_id));

create policy competition_own_or_guardian_select on public.competition_entries for select
using (account_id = auth.uid() or public.is_linked_guardian(account_id));
create policy competition_child_insert on public.competition_entries for insert
with check (account_id = auth.uid() and verified_points = 0);

create or replace view public.leaderboard_public as
select date, grade, display_name, avatar, verified_points
from public.competition_entries;

grant select on public.leaderboard_public to authenticated;

create table if not exists public.competition_status (
  account_id uuid not null references public.profiles(id) on delete cascade,
  grade int not null check (grade between 1 and 10),
  date date not null,
  completed boolean not null default false,
  verified_score int not null default 0,
  participant_count int not null default 0,
  rank int not null default 0,
  primary key (account_id, grade)
);

alter table public.competition_status enable row level security;
create policy competition_status_own_or_guardian_select on public.competition_status for select
using (account_id = auth.uid() or public.is_linked_guardian(account_id));
create policy competition_status_child_insert on public.competition_status for insert
with check (
  account_id = auth.uid()
  and verified_score = 0
  and participant_count = 0
  and rank = 0
  and completed = false
);
create policy competition_status_child_update on public.competition_status for update
using (account_id = auth.uid())
with check (
  account_id = auth.uid()
  and verified_score = 0
  and participant_count = 0
  and rank = 0
  and completed = false
);

create table if not exists public.spelling_words (
  word text primary key,
  hint text not null,
  meaning text not null,
  example_sentence text not null,
  category text not null,
  grade int not null check (grade between 1 and 10),
  difficulty text not null
);

alter table public.spelling_words enable row level security;
create policy spelling_words_authenticated_select on public.spelling_words for select
to authenticated using (true);

insert into public.spelling_words(word,hint,meaning,example_sentence,category,grade,difficulty) values
('cat','A small furry pet','A small domesticated animal','The cat slept on the rug','Animals',1,'easy'),
('sun','It shines in the sky','The star that gives Earth light and heat','The sun rose over the hill','Nature',1,'easy'),
('book','You read pages in it','A set of written pages bound together','I read a book before bed','School',1,'easy'),
('happy','Feeling joyful','Feeling pleased or content','The happy child smiled','Feelings',1,'easy'),
('friend','A person you like and trust','A person you know well and like','My friend helped me','People',1,'medium'),
('garden','A place where plants grow','A plot of ground for growing plants','We planted flowers in the garden','Nature',2,'easy'),
('school','A place where children learn','A place for teaching and learning','We walked to school together','School',2,'easy'),
('rainbow','Colorful arc after rain','An arc of colors in the sky','A rainbow appeared after the rain','Nature',2,'medium'),
('because','A word that gives a reason','For the reason that','I smiled because I was happy','Words',2,'medium'),
('picture','An image you can see','A drawing or photograph','She drew a picture of a bird','Art',2,'medium'),
('journey','A trip from one place to another','An act of traveling','Our journey took two hours','Travel',3,'medium'),
('enough','As much as is needed','Sufficient in quantity or amount','We had enough food for everyone','Words',3,'medium'),
('island','Land surrounded by water','A piece of land surrounded by water','The island was covered in trees','Geography',3,'medium'),
('beautiful','Very pleasing to see','Pleasing to the senses or mind','The beautiful flowers opened','Describing',3,'medium'),
('important','Something that matters greatly','Having great value or significance','It is important to be kind','Describing',3,'medium'),
('weather','Sun rain wind or snow','The state of the atmosphere','The weather was sunny today','Nature',4,'medium'),
('answer','A response to a question','A reply to a question','She wrote the answer carefully','School',4,'easy'),
('library','A place with many books','A place where books are kept for reading','We visited the library','School',4,'medium'),
('country','A nation with its own government','A nation with its own territory','France is a country in Europe','Geography',4,'medium'),
('thought','An idea in your mind','An idea or opinion produced by thinking','I had a thought about the story','Words',4,'medium'),
('adventure','An exciting experience','An unusual or exciting experience','Our forest walk was an adventure','Travel',5,'medium'),
('curious','Eager to know or learn','Eager to know or understand','The curious child asked many questions','Feelings',5,'medium'),
('history','Events from the past','The study of past events','We learned history in class','School',5,'medium'),
('mountain','A very high natural hill','A large natural elevation of land','Snow covered the mountain','Geography',5,'medium'),
('patient','Able to wait calmly','Able to accept delay without anger','The patient student waited quietly','Describing',5,'medium'),
('ancient','Very old','Belonging to the distant past','We studied ancient Egypt','History',6,'medium'),
('brilliant','Very bright or excellent','Exceptionally clever or bright','She had a brilliant idea','Describing',6,'medium'),
('courage','Strength to face fear','The ability to face danger or difficulty','He showed courage during the storm','Feelings',6,'medium'),
('environment','The world around us','The surroundings in which people live','We must protect the environment','Science',6,'challenge'),
('sincerely','In a genuine and honest way','In a genuine or honest manner','She sincerely thanked her friend','Words',6,'challenge'),
('achievement','Something accomplished successfully','A result gained by effort','Winning the award was a great achievement','Learning',7,'challenge'),
('consequence','A result of an action','A result or effect of an action','Every action has a consequence','Words',7,'challenge'),
('magnificent','Very impressive or beautiful','Extremely beautiful or impressive','The magnificent castle stood on a hill','Describing',7,'challenge'),
('necessary','Needed to achieve something','Required to be done or present','Water is necessary for life','Words',7,'challenge'),
('responsible','In charge or accountable','Having duty or control for something','She was responsible for the project','Describing',7,'challenge'),
('accommodation','A place to stay','A place where someone may live or stay','We booked accommodation near the beach','Travel',8,'challenge'),
('conscience','Inner sense of right and wrong','A sense of moral right and wrong','His conscience told him to apologize','Feelings',8,'challenge'),
('extraordinary','Very unusual or remarkable','Very unusual or remarkable','The team made an extraordinary discovery','Describing',8,'challenge'),
('maintenance','Keeping something in good condition','The process of preserving something','The building needs regular maintenance','Science',8,'challenge'),
('perseverance','Continued effort despite difficulty','Persistence in doing something difficult','Perseverance helped him finish the race','Feelings',8,'challenge'),
('appreciation','Recognition of value or quality','Recognition and enjoyment of value','We showed appreciation for her help','Feelings',9,'challenge'),
('bibliography','A list of sources used','A list of books and sources for a topic','The report included a bibliography','School',9,'challenge'),
('entrepreneur','A person who starts a business','A person who organizes and runs a business','The entrepreneur opened a new shop','People',9,'challenge'),
('sophisticated','Complex or highly developed','Complex refined or advanced','The device had a sophisticated design','Describing',9,'challenge'),
('unprecedented','Never happened before','Never known or experienced before','The storm brought unprecedented rain','Nature',9,'challenge'),
('acquiescence','Agreement without protest','Acceptance without objection','His acquiescence ended the argument','Words',10,'challenge'),
('conscientious','Careful and responsible','Wishing to do work carefully and well','She was a conscientious student','Describing',10,'challenge'),
('miscellaneous','Made up of varied items','Consisting of varied or mixed items','The box held miscellaneous objects','Words',10,'challenge'),
('pronunciation','The way a word is spoken','The way in which a word is spoken','We practiced the pronunciation aloud','Language',10,'challenge'),
('susceptible','Likely to be affected','Likely to be influenced or harmed','Young plants are susceptible to frost','Science',10,'challenge')
on conflict (word) do nothing;

create or replace function public.get_daily_competition(p_grade int)
returns table(
  word text,
  hint text,
  meaning text,
  example_sentence text,
  category text,
  grade int,
  difficulty text,
  position int
)
language sql
stable
security invoker
as $$
  with ordered as (
    select w.*, row_number() over (order by w.word) as rn
    from public.spelling_words w
    where w.grade = p_grade
  ),
  counts as (
    select count(*)::int as total from ordered
  ),
  seed as (
    select (cast(to_char(current_date, 'YYYYMMDD') as int) + p_grade) as value
  )
  select o.word, o.hint, o.meaning, o.example_sentence, o.category, o.grade, o.difficulty, g::int as position
  from generate_series(0, 4) g
  join seed s on true
  join counts c on true
  join ordered o on o.rn = (((s.value + g * 7) % c.total) + 1)
  order by g;
$$;

create or replace function public.submit_competition(
  p_grade int,
  p_answers jsonb
)
returns jsonb
language plpgsql
security definer set search_path = public
as $$
declare
  uid uuid := auth.uid();
  role_name text;
  today date := current_date;
  existing boolean;
  score int := 0;
  answer_row jsonb;
  expected text;
  answer text;
  expected_words text[];
  entry_count int;
  rank_value int;
begin
  if uid is null then raise exception 'Authentication required'; end;
  select role into role_name from public.profiles where id = uid;
  if role_name <> 'child' then raise exception 'Only child accounts can enter'; end;
  select completed into existing
  from public.competition_status
  where account_id = uid and grade = p_grade and date = today;
  if coalesce(existing, false) then
    return jsonb_build_object('duplicate', true);
  end;
  if jsonb_array_length(p_answers) <> 5 then
    raise exception 'Five answers required';
  end;
  select array_agg(word order by position) into expected_words
  from public.get_daily_competition(p_grade);
  for answer_row in
    select value, ordinality
    from jsonb_array_elements(p_answers) with ordinality
  loop
    expected := expected_words[answer_row.ordinality];
    if lower(trim(answer_row.value->>'word')) <> lower(trim(expected)) then
      raise exception 'Answer word does not match today contest';
    end;
    answer := answer_row.value->>'answer';
    if lower(trim(answer)) = lower(trim(expected)) then
      score := score + 10;
    end;
  end loop;
  insert into public.competition_entries(
    date, grade, account_id, display_name, avatar, verified_points
  )
  select today, p_grade, uid,
         coalesce(cp.name, p.name),
         coalesce(cp.avatar, 'smile'),
         score
  from public.profiles p
  left join public.child_profiles cp on cp.account_id = p.id
  where p.id = uid
  on conflict (date, grade, account_id)
  do update set verified_points = excluded.verified_points,
                display_name = excluded.display_name,
                avatar = excluded.avatar,
                completed_at = now();
  select count(*) into entry_count
  from public.competition_entries
  where date = today and grade = p_grade;
  select count(*) + 1 into rank_value
  from public.competition_entries
  where date = today and grade = p_grade and verified_points > score;
  insert into public.competition_status(
    account_id, grade, date, completed, verified_score,
    participant_count, rank
  )
  values (uid, p_grade, today, true, score, entry_count, rank_value)
  on conflict (account_id, grade)
  do update set date = today,
                completed = true,
                verified_score = score,
                participant_count = entry_count,
                rank = rank_value;
  return jsonb_build_object(
    'duplicate', false,
    'verified_score', score,
    'participant_count', entry_count,
    'rank', rank_value
  );
end;
$$;
