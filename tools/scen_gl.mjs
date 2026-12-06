export default async ({ goto, eval: ev, shot, sleep }) => {
  await goto('file:///tmp/gltest.html');
  await sleep(500);
  console.log('INFO', JSON.stringify(await ev('window.info')));
  await shot('/tmp/gltest.png');
};