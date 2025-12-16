import HomepageFeatures from '@site/src/components/HomepageFeatures';
import Layout from '@theme/Layout';
import clsx from 'clsx';
import Link from '@docusaurus/Link';

const HomepageHeader = () => {
  return (
    <header className={clsx('hero hero--primary', 'heroBanner')}>
      <div className="container text--center">
        <h1 className="hero__title">Physical AI & Humanoid Robotics Curriculum</h1>
        <p className="hero__subtitle">A comprehensive 4-module curriculum for embodied artificial intelligence</p>
        <div className="button-group button-group--center">
          <Link className="button button--secondary button--lg margin-horiz--md" to="/docs/module-1-ros-nervous-system/week-1-introduction">
            Start Learning - 13 Weeks to Mastery
          </Link>
          <Link className="button button--primary button--lg margin-horiz--md" to="/docs/module-1-ros-nervous-system">
            Browse Modules
          </Link>
        </div>
      </div>
    </header>
  );
};

export default function Home() {
  return (
    <Layout
      title="Physical AI Curriculum"
      description="A comprehensive curriculum for Physical AI & Humanoid Robotics">
      <HomepageHeader />
      <main>
        <HomepageFeatures />
      </main>
    </Layout>
  );
}